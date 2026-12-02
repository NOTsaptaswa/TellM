import SwiftUI

/// Brand moment on launch, matching M's own brand video: lavender, the white
/// wave drawing itself in, M's line, and tellm.co. Home loads underneath, so
/// the splash doubles as loading time.
struct SplashView: View {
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

            VStack(spacing: 26) {
                MLogoShape()
                    .fill(.white)
                    .frame(width: logoWidth, height: logoWidth / MLogoShape.aspectRatio)
                    // Reveal left to right, like the wave being drawn.
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: logoWidth * reveal)
                    }

                Text("Your kitchen is our headache")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(.white)
                    .opacity(showsTagline ? 1 : 0)
                    .offset(y: showsTagline ? 0 : 8)
            }

            VStack {
                Spacer()
                Text("tellm.co")
                    .font(.headline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.9))
                    .opacity(showsTagline ? 1 : 0)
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
