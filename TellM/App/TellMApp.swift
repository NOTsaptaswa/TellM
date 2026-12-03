import SwiftUI

@main
struct TellMApp: App {
    @State private var environment = AppEnvironment.live()

    var body: some Scene {
        WindowGroup {
            LaunchView(environment: environment)
                .environment(environment)
                .environment(environment.planStore)
                .tint(Theme.ink)
                // Large sizes are supported. Past AX3 a phone layout stops being
                // useful, so text stops growing there.
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
    }
}

/// Splash, then a short hand-off where M's logo glides into Home's header
/// while the lavender melts away and Home rises in, then Home.
/// A view (not the App) owns this, so the hand-off animates.
private struct LaunchView: View {
    let environment: AppEnvironment

    enum Phase { case splash, handingOff, done }

    @State private var phase = Phase.splash
    /// Lets the splash's logo glide into Home's header logo.
    @Namespace private var logo
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Home builds and starts loading under the splash.
            HomeView(
                today: TodayViewModel(service: environment.service, planStore: environment.planStore),
                chat: TellMViewModel(service: environment.service),
                menu: MenuReviewViewModel(service: environment.service, planStore: environment.planStore),
                logoNamespace: logo,
                hidesLogo: phase != .done,
                isRevealed: phase != .splash
            )
            .accessibilityHidden(phase != .done)

            if phase != .done {
                SplashView(logoNamespace: logo, isHandingOff: phase == .handingOff) {
                    Task { await handOff() }
                }
                .zIndex(1)
            }
        }
    }

    private func handOff() async {
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.4)) { phase = .done }
            return
        }
        withAnimation(.smooth(duration: 0.7)) { phase = .handingOff }
        try? await Task.sleep(for: .seconds(0.75))
        phase = .done   // the splash logo now sits exactly on Home's logo
    }
}

extension View {
    /// Injects everything a screen needs, for SwiftUI previews.
    func previewEnvironment(_ environment: AppEnvironment = .preview()) -> some View {
        self.environment(environment)
            .environment(environment.planStore)
            .tint(Theme.ink)
    }
}
