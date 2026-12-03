import SwiftUI

// MARK: - Card

/// Flat card: surface colour and a hairline border. No shadows, no blur.
struct CardModifier: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .strokeBorder(Theme.border, lineWidth: 1)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        modifier(CardModifier(padding: padding))
    }
}

// MARK: - Labels

/// Small uppercase label above a section, e.g. "TONIGHT · 8:00 PM".
struct Eyebrow: View {
    let text: String
    var color: Color = .secondary

    var body: some View {
        Text(text.uppercased())
            .font(.eyebrow)
            .tracking(1.2)
            .foregroundStyle(color)
            .accessibilityLabel(text)
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Eyebrow(text: text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Buttons

/// Full-width ink capsule, the one main action on a screen.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headlineRounded)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, 20)
            .foregroundStyle(Theme.onInk)
            .background(Theme.ink.opacity(isEnabled ? 1 : 0.35), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .foregroundStyle(Theme.ink)
            .background(Theme.surfaceMuted, in: Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// Round icon button (close, back).
struct CircleIconButtonStyle: ButtonStyle {
    var size: CGFloat = 36

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.ink)
            .frame(width: size, height: size)
            .background(Theme.surfaceMuted, in: Circle())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - Pills

/// Small capsule with an optional leading dot or icon, e.g. "● Lakshmi is cooking".
struct MetaPill: View {
    let text: String
    var dot: Color?
    var symbol: String?

    var body: some View {
        HStack(spacing: 6) {
            if let dot {
                Circle().fill(dot).frame(width: 7, height: 7).accessibilityHidden(true)
            }
            if let symbol {
                Image(systemName: symbol).accessibilityHidden(true)
            }
            Text(text)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Theme.surfaceMuted, in: Capsule())
    }
}

// MARK: - Chip

struct Chip: View {
    enum Tone { case plain, ink, lavender }

    let text: String
    var tone: Tone = .plain

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background, in: Capsule())
    }

    private var foreground: Color {
        switch tone {
        case .plain: Theme.ink
        case .ink: Theme.onInk
        case .lavender: Theme.onLavender
        }
    }

    private var background: Color {
        switch tone {
        case .plain: Theme.fill
        case .ink: Theme.ink
        case .lavender: Theme.lavender
        }
    }
}

// MARK: - Avatars

/// M's avatar: the white wave on M's lavender, like the brand video.
struct MAvatar: View {
    var size: CGFloat = 32

    var body: some View {
        MLogoShape()
            .fill(.white)
            .frame(width: size * 0.58, height: size * 0.58 / MLogoShape.aspectRatio)
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Theme.lavenderTop, Theme.lavenderBottom],
                                       startPoint: .top, endPoint: .bottom), in: Circle())
            .accessibilityHidden(true)
    }
}

// MARK: - Adaptive stack

/// A row that becomes a column at accessibility text sizes, so nothing gets
/// squashed or truncated when the text is large.
struct AdaptiveStack<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var spacing: CGFloat = 12
    @ViewBuilder let content: () -> Content

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: spacing / 2, content: content)
        } else {
            HStack(alignment: .center, spacing: spacing, content: content)
        }
    }
}

// MARK: - Step label

/// "Step 1 of 2 · Review", so people always know where they are.
struct StepLabel: View {
    let step: Int
    let total: Int
    let title: String

    init(step: Int, of total: Int, title: String) {
        self.step = step
        self.total = total
        self.title = title
    }

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                ForEach(1...total, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? Theme.lavender : index < step ? Theme.ink : Theme.border)
                        .frame(width: index == step ? 18 : 6, height: 6)
                }
            }
            Eyebrow(text: "Step \(step) of \(total) · \(title)")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step) of \(total), \(title)")
    }
}

// MARK: - Launch hand-off

/// Fades a block in while it rises a little, after a short delay set by its
/// `order`, so Home arrives top to bottom. Without motion: a plain fade.
private struct RiseIn: ViewModifier {
    let isVisible: Bool
    let order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible || reduceMotion ? 0 : 18)
            .animation(.smooth(duration: 0.55).delay(isVisible ? 0.32 + Double(order) * 0.07 : 0),
                       value: isVisible)
    }
}

extension View {
    func riseIn(_ isVisible: Bool, order: Int) -> some View {
        modifier(RiseIn(isVisible: isVisible, order: order))
    }

    /// Ties M's logo across screens so it can glide from one place to another.
    /// The `isSource` copy sets the position; the other one moves to it.
    @ViewBuilder
    func matchedLogo(in namespace: Namespace.ID?, isSource: Bool, isActive: Bool = true) -> some View {
        if let namespace {
            matchedGeometryEffect(id: isActive ? "mLogo" : "mLogo-idle", in: namespace,
                                  properties: .frame, isSource: isSource)
        } else {
            self
        }
    }
}
