import Foundation
import Observation

@MainActor
@Observable
final class TellMViewModel {
    /// Talking instead of typing: words land in the message box to edit or send.
    enum VoiceState: Equatable {
        case idle
        case starting
        case listening
        case failed(String)
    }

    var draft: String
    private(set) var voice: VoiceState = .idle
    private(set) var messages: [ChatMessage] = []
    private(set) var isAwaitingReply = false
    /// Changes whenever the conversation grows, so the view can scroll down.
    private(set) var scrollToken = 0
    /// Read out by VoiceOver once M finishes a reply.
    private(set) var announcement: String?

    let suggestions: [String]
    private let service: any KitchenServicing
    private let speech: any SpeechTranscribing
    private var replyTask: Task<Void, Never>?
    private var voiceTask: Task<Void, Never>?
    /// What was typed before the mic went on, so speech adds to it.
    private var draftBeforeVoice = ""

    /// Starter prompts shown before the first message.
    static let starterPrompts = [
        "My parents are coming for dinner on Saturday. Papa needs low salt.",
        "We're out of curd",
    ]

    init(service: any KitchenServicing,
         speech: any SpeechTranscribing = SpeechTranscriber(),
         suggestions: [String] = TellMViewModel.starterPrompts) {
        self.service = service
        self.speech = speech
        self.draft = ""
        self.suggestions = suggestions
    }

    var canSend: Bool {
        !isAwaitingReply && !trimmedDraft.isEmpty
    }

    /// True between sending and M's first word, to show the typing dots.
    var isWaitingForFirstWord: Bool {
        isAwaitingReply && messages.last?.author == .you
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Intents

    var isListening: Bool {
        voice == .starting || voice == .listening
    }

    var voiceError: String? {
        if case .failed(let message) = voice { return message }
        return nil
    }

    func send() {
        if isListening { stopListening() }
        guard canSend else { return }
        let message = ChatMessage(author: .you, text: trimmedDraft, status: .sending)
        draft = ""
        messages.append(message)
        requestReply(to: message)
    }

    func useSuggestion(_ suggestion: String) {
        draft = suggestion
    }

    /// Retries a message that didn't send, or a reply that got cut off.
    func retry(_ messageID: UUID) {
        guard !isAwaitingReply,
              let index = messages.firstIndex(where: { $0.id == messageID }),
              messages[index].isFailed
        else { return }

        switch messages[index].author {
        case .you:
            messages[index].status = .sending
            requestReply(to: messages[index])
        case .m:
            guard let sourceID = messages[index].replyTo,
                  let source = messages.first(where: { $0.id == sourceID })
            else { return }
            messages.remove(at: index)
            requestReply(to: source)
        }
    }

    func cancelReply() {
        replyTask?.cancel()
    }

    // MARK: - Voice

    func toggleListening() {
        isListening ? stopListening() : startListening()
    }

    func startListening() {
        guard !isListening else { return }
        draftBeforeVoice = trimmedDraft
        voice = .starting
        voiceTask = Task { [weak self] in await self?.listen() }
    }

    func stopListening() {
        guard isListening else { return }
        voice = .idle
        Task { await speech.stop() }
    }

    func dismissVoiceError() {
        if voiceError != nil { voice = .idle }
    }

    private func listen() async {
        do {
            let stream = try await speech.transcribe()
            guard voice == .starting else {
                // Tapped stop while permissions were being asked.
                await speech.stop()
                return
            }
            voice = .listening
            for try await heard in stream {
                draft = draftBeforeVoice.isEmpty ? heard : "\(draftBeforeVoice) \(heard)"
            }
            if isListening { voice = .idle }
        } catch let error as SpeechError {
            voice = .failed(error.message)
        } catch {
            voice = .failed(SpeechError.unavailable.message)
        }
    }

    // MARK: - Streaming

    private func requestReply(to message: ChatMessage) {
        isAwaitingReply = true
        scrollToken += 1
        replyTask = Task { [weak self] in
            await self?.streamReply(to: message)
        }
    }

    private func streamReply(to message: ChatMessage) async {
        defer {
            isAwaitingReply = false
            scrollToken += 1
        }
        var replyID: UUID?

        do {
            let stream = try await service.reply(to: message.text)
            setStatus(.sent, for: message.id)

            for try await chunk in stream {
                let id = replyID ?? startReply(to: message.id)
                replyID = id
                append(chunk, to: id)
            }
            if let replyID { finishReply(replyID) }
        } catch is CancellationError {
            if let replyID { finishReply(replyID) }
        } catch {
            let appError = AppError(error)
            if let replyID {
                // M started answering, then got cut off: keep what arrived.
                setStatus(.failed(appError), for: replyID)
            } else {
                // The message never got through.
                setStatus(.failed(appError), for: message.id)
            }
        }
    }

    private func startReply(to messageID: UUID) -> UUID {
        let reply = ChatMessage(author: .m, text: "", status: .streaming, replyTo: messageID)
        messages.append(reply)
        return reply.id
    }

    private func append(_ chunk: String, to id: UUID) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        messages[index].text += chunk
        scrollToken += 1
    }

    private func finishReply(_ id: UUID) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        messages[index].status = .sent
        announcement = "M replied: \(messages[index].text)"
    }

    private func setStatus(_ status: ChatMessage.Status, for id: UUID) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        messages[index].status = status
    }
}
