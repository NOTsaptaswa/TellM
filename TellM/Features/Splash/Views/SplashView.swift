import SwiftUI

/// Brand moment on launch, matching M's own brand video: lavender, the white
/// wave drawing itself in, M's line, and tellm.co. Home loads underneath, so
/// the splash doubles as loading time.
struct SplashView: View {
    /// Shared with Home's header logo, so this logo can glide into it.
    var logoNamespace: Namespace.ID? = nil
    /// True during the hand-off: the wave flies to Home's header and turns
    /// ink, while the lavender melts into Home's lilac wash.
    var isHandingOff = false
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reveal: CGFloat = 0
    @State private var showsTagline = false

    private let logoWidth: CGFloat = 150

    var body: some View {
        ZStack {
            // Starts on the same colour as the system launch screen, so there's no flash.
            LinearGradient(colors: [Theme.lavenderTop, Theme.lavenderBottom],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .opacity(isHandingOff ? 0 : 1)

            VStack(spacing: 26) {
                MLogoShape()
                    .fill(isHandingOff ? Theme.ink : .white)
                    // Reveal left to right, like the wave being drawn.
                    .mask(alignment: .leading) {
                        GeometryReader { geometry in
                            Rectangle().frame(width: geometry.size.width * reveal)
                        }
                    }
                    // During the hand-off it takes the place and size of Home's logo.
                    .matchedLogo(in: logoNamespace, isSource: false, isActive: isHandingOff)
                    .frame(width: logoWidth, height: logoWidth / MLogoShape.aspectRatio)

                Text("Your kitchen is our headache")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(.white)
                    .opacity(showsTagline && !isHandingOff ? 1 : 0)
                    .offset(y: showsTagline ? 0 : 8)
                    // Gone quickly, so it never sits over Home's cards.
                    .animation(.easeOut(duration: 0.18), value: isHandingOff)
            }

            VStack {
                Spacer()
                Text("tellm.co")
                    .font(.headline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .opacity(showsTagline && !isHandingOff ? 1 : 0)
                    .animation(.easeOut(duration: 0.18), value: isHandingOff)
                    .padding(.bottom, 24)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("M. Your kitchen is our headache.")
        .task { await play() }
    }

    private func play() async {
        if reduceMotion {
            // No movement: show everything at once, then a short pause.
            reveal = 1
            showsTagline = true
            try? await Task.sleep(for: .seconds(1))
        } else {
            withAnimation(.easeInOut(duration: 0.9)) { reveal = 1 }
            try? await Task.sleep(for: .seconds(0.7))
            withAnimation(.easeOut(duration: 0.5)) { showsTagline = true }
            try? await Task.sleep(for: .seconds(1.1))
        }
        onFinish()
    }
}

#Preview {
    SplashView {}
}
