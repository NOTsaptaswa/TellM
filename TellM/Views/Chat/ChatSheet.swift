import SwiftUI

/// Tell M: a chat for anything outside the daily menu (guests, a change of
/// plan, running low on something). Opened from the floating button on Home.
struct ChatSheet: View {
    let chat: TellMViewModel
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            ChatView(chat: chat, onClose: onClose)
        }
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
    }
}

/// Type or pick a suggestion; M's reply streams in.
struct ChatView: View {
    @Bindable var chat: TellMViewModel
    let onClose: () -> Void

    @FocusState private var composerFocused: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    MBubble(text: "What's happening in the kitchen? Tell me in your own words and I'll handle the rest.")

                    if chat.messages.isEmpty && chat.draft.isEmpty {
                        suggestions.transition(.opacity)
                    }

                    ForEach(chat.messages) { message in
                        MessageRow(message: message, retry: { chat.retry(message.id) })
                    }

                    if chat.isWaitingForFirstWord {
                        TypingIndicator().transition(.opacity)
                    }

                    Color.clear.frame(height: 1).id(Self.bottomID)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 16)
                .animation(.snappy, value: chat.messages.count)
                .animation(.snappy, value: chat.draft.isEmpty)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: chat.scrollToken) {
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo(Self.bottomID, anchor: .bottom)
                }
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) { composer }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    MAvatar(size: 24)
                    Text("M").font(.headlineRounded)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Chat with M")
                .accessibilityAddTraits(.isHeader)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                }
                .buttonStyle(CircleIconButtonStyle(size: 32))
                .accessibilityLabel("Close")
            }
        }
        .onChange(of: chat.announcement) { _, announcement in
            guard let announcement else { return }
            AccessibilityNotification.Announcement(announcement).post()
        }
        .sensoryFeedback(.impact(weight: .light), trigger: chat.messages.count)
    }

    private static let bottomID = "bottom"

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(chat.suggestions, id: \.self) { suggestion in
                Button {
                    chat.useSuggestion(suggestion)
                    composerFocused = true
                } label: {
                    Text(suggestion)
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Theme.surfaceMuted, in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Suggestion: \(suggestion)")
                .accessibilityHint("Puts this in the message box")
            }
        }
        .padding(.leading, 38)
    }

    private var composer: some View {
        VStack(spacing: 6) {
        if let message = chat.voiceError {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "mic.slash.fill")
                    .accessibilityHidden(true)
                Text(message)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { chat.dismissVoiceError() } label: { Image(systemName: "xmark") }
                    .accessibilityLabel("Dismiss")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 24)
            .transition(.opacity)
        }
        HStack(alignment: .bottom, spacing: 0) {
            TextField(chat.isListening ? "Listening…" : "Tell M anything…", text: $chat.draft, axis: .vertical)
                .lineLimit(1...5)
                .focused($composerFocused)
                .submitLabel(.send)
                // Multi-line fields insert "\n" on Return; treat it as Send instead.
                .onChange(of: chat.draft) { _, newValue in
                    guard newValue.hasSuffix("\n") else { return }
                    chat.draft = String(newValue.dropLast())
                    chat.send()
                }
                .padding(.leading, 18)
                .padding(.vertical, 13)
                .accessibilityLabel("Message to M")

            MicButton(isListening: chat.isListening) {
                composerFocused = false
                chat.toggleListening()
            }
            .disabled(chat.isAwaitingReply)
            .padding(.vertical, 6)

            Button {
                chat.send()
            } label: {
                Image(systemName: "arrow.up")
                    .font(.body.weight(.bold))
                    .foregroundStyle(Theme.onInk)
                    .frame(width: 38, height: 38)
                    .background(Theme.ink.opacity(chat.canSend ? 1 : 0.25), in: Circle())
            }
            .disabled(!chat.canSend)
            .padding(6)
            .accessibilityLabel("Send")
            .accessibilityHint(chat.isAwaitingReply ? "Wait for M to finish replying" : "Sends your message to M")
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous)
            .strokeBorder(chat.isListening ? Theme.lavender : Theme.border, lineWidth: chat.isListening ? 1.5 : 1))
        .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
        .background(Theme.background)
        .animation(.snappy, value: chat.voice)
        .onDisappear { chat.stopListening() }
    }
}

/// Talk instead of type. While listening it turns lavender, pulses, and
/// becomes a stop button; the words appear in the box as you speak.
private struct MicButton: View {
    let isListening: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        Button(action: action) {
            Image(systemName: isListening ? "stop.fill" : "mic.fill")
                .font(.body.weight(.semibold))
                .contentTransition(.symbolEffect(.replace))
                .foregroundStyle(isListening ? Theme.onLavender : .secondary)
                .frame(width: 38, height: 38)
                .background {
                    if isListening {
                        Circle().fill(Theme.lavender)
                        Circle()
                            .stroke(Theme.lavender.opacity(0.5), lineWidth: 2)
                            .scaleEffect(pulsing ? 1.45 : 1)
                            .opacity(pulsing ? 0 : 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .light), trigger: isListening)
        .onChange(of: isListening, initial: true) { _, listening in
            guard listening, !reduceMotion else { pulsing = false; return }
            pulsing = false
            withAnimation(.easeOut(duration: 1.2).repeatForever(autoreverses: false)) { pulsing = true }
        }
        .accessibilityLabel(isListening ? "Stop listening" : "Talk to M")
        .accessibilityHint(isListening ? "Keeps what you said in the message box" : "Speak, and your words appear in the message box")
    }
}

// MARK: - Messages

private struct MBubble: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            MAvatar(size: 28)
            Text(text)
                .font(.body)
                .padding(14)
                .background(Theme.surface, in: BubbleShape(author: .m))
            Spacer(minLength: 24)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("M said: \(text)")
    }
}

private struct MessageRow: View {
    let message: ChatMessage
    let retry: () -> Void

    var body: some View {
        switch message.author {
        case .you: yours
        case .m: ms
        }
    }

    private var yours: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text(message.text)
                .font(.body)
                .foregroundStyle(Theme.onInk)
                .padding(14)
                .background(Theme.ink.opacity(message.isFailed ? 0.45 : 1), in: BubbleShape(author: .you))
                .accessibilityLabel("You said: \(message.text)")

            switch message.status {
            case .sending:
                Text("Sending…").font(.caption).foregroundStyle(.secondary)
            case .failed(let error):
                Button(action: retry) {
                    Label("\(error.title). Tap to retry", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.error)
                }
                .accessibilityLabel("Message didn't send. \(error.message)")
                .accessibilityHint("Sends it again")
            case .sent, .streaming:
                EmptyView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.leading, 48)
    }

    private var ms: some View {
        HStack(alignment: .top, spacing: 10) {
            MAvatar(size: 28)
            VStack(alignment: .leading, spacing: 10) {
                if !message.text.isEmpty {
                    Text(message.text)
                        .font(.body)
                        .padding(14)
                        .background(Theme.surface, in: BubbleShape(author: .m))
                        .accessibilityLabel(message.status == .streaming ? "M is replying" : "M said: \(message.text)")
                }

                if case .failed(let error) = message.status {
                    ErrorBanner(error: error, action: retry)
                }
            }
        }
        .padding(.trailing, 24)
    }
}

/// Speech-bubble shape with one squarer corner on the speaker's side.
private struct BubbleShape: Shape {
    let author: ChatMessage.Author

    func path(in rect: CGRect) -> Path {
        let big: CGFloat = 20
        let small: CGFloat = 6
        let radii = author == .you
            ? RectangleCornerRadii(topLeading: big, bottomLeading: big, bottomTrailing: small, topTrailing: big)
            : RectangleCornerRadii(topLeading: small, bottomLeading: big, bottomTrailing: big, topTrailing: big)
        return UnevenRoundedRectangle(cornerRadii: radii, style: .continuous).path(in: rect)
    }
}

#Preview {
    let environment = AppEnvironment.preview()
    return ChatSheet(chat: TellMViewModel(service: environment.service)) {}
        .previewEnvironment(environment)
}
