import AVFoundation
import Speech

/// Turns speech into text for the Tell M message box.
protocol SpeechTranscribing: Sendable {
    /// Starts listening. Yields the full transcript so far, each time it changes.
    func transcribe() async throws -> AsyncThrowingStream<String, Error>
    /// Stops listening; the stream finishes with what was heard.
    func stop() async
}

enum SpeechError: Error, Equatable {
    case speechDenied
    case microphoneDenied
    case unavailable

    var message: String {
        switch self {
        case .speechDenied: "Allow Speech Recognition for M in Settings to talk instead of type."
        case .microphoneDenied: "Allow the microphone for M in Settings to talk instead of type."
        case .unavailable: "Voice isn't available right now. You can still type."
        }
    }
}

/// Apple's on-device speech recognition (Speech + AVAudioEngine). No packages.
actor SpeechTranscriber: SpeechTranscribing {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-IN")) ?? SFSpeechRecognizer()
    private var engine: AVAudioEngine?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func transcribe() async throws -> AsyncThrowingStream<String, Error> {
        guard await Self.speechAuthorized() else { throw SpeechError.speechDenied }
        guard await AVAudioApplication.requestRecordPermission() else { throw SpeechError.microphoneDenied }
        guard let recognizer, recognizer.isAvailable else { throw SpeechError.unavailable }
        tearDown()

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        // No usable microphone (e.g. some simulators): fail cleanly, don't crash.
        guard format.sampleRate > 0, format.channelCount > 0 else { throw SpeechError.unavailable }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }
        input.installTap(onBus: 0, bufferSize: 1024, format: format, block: Self.tap(appendingTo: request))
        engine.prepare()
        try engine.start()

        let (stream, continuation) = AsyncThrowingStream<String, Error>.makeStream()
        task = recognizer.recognitionTask(with: request) { result, error in
            if let result {
                continuation.yield(result.bestTranscription.formattedString)
                if result.isFinal { continuation.finish() }
            } else if error != nil {
                // Stopping early also ends here; keep what was already heard.
                continuation.finish()
            }
        }
        continuation.onTermination = { [weak self] _ in
            Task { await self?.stop() }
        }
        self.engine = engine
        self.request = request
        return stream
    }

    func stop() {
        tearDown()
    }

    private func tearDown() {
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.finish()
        engine = nil
        request = nil
        task = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Built outside the actor so the audio thread never touches actor state.
    private nonisolated static func tap(appendingTo request: SFSpeechAudioBufferRecognitionRequest) -> AVAudioNodeTapBlock {
        { buffer, _ in request.append(buffer) }
    }

    private static func speechAuthorized() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }
}
