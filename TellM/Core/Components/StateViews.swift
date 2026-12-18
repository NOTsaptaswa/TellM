import SwiftUI

/// Inline error that keeps the rest of the screen usable.
struct ErrorBanner: View {
    let title: String
    let message: String
    var symbol: String
    var actionTitle: String?
    var action: (() -> Void)?

    init(error: AppError, actionTitle: String? = "Try again", action: (() -> Void)? = nil) {
        self.init(title: error.title, message: error.message, symbol: error.symbol,
                  actionTitle: actionTitle, action: action)
    }

    init(title: String, message: String, symbol: String, actionTitle: String?, action: (() -> Void)?) {
        self.title = title
        self.message = message
        self.symbol = symbol
        self.actionTitle = actionTitle
        self.action = action
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.error)
                .font(.body.weight(.semibold))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.error)
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.errorFill, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Three bouncing dots while M thinks. Fades instead of bouncing with Reduce Motion.
struct TypingIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animating = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            MAvatar()
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(.secondary)
                        .frame(width: 7, height: 7)
                        .offset(y: animating && !reduceMotion ? -3 : 2)
                        .opacity(animating ? 1 : 0.4)
                        .animation(
                            .easeInOut(duration: 0.5).repeatForever().delay(Double(index) * 0.15),
                            value: animating
                        )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .onAppear { animating = true }
        .accessibilityElement()
        .accessibilityLabel("M is typing")
    }
}
