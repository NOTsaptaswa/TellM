import SwiftUI

@main
struct TellMApp: App {
    @State private var environment = AppEnvironment.live()
    @State private var showsSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                // Home builds and starts loading under the splash.
                HomeView(
                    today: TodayViewModel(service: environment.service, planStore: environment.planStore),
                    chat: TellMViewModel(service: environment.service),
                    menu: MenuReviewViewModel(service: environment.service, planStore: environment.planStore)
                )
                .accessibilityHidden(showsSplash)

                if showsSplash {
                    SplashView {
                        withAnimation(.easeInOut(duration: 0.45)) { showsSplash = false }
                    }
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
            .environment(environment)
            .environment(environment.planStore)
            .tint(Theme.ink)
            // Large sizes are supported. Past AX3 a phone layout stops being
            // useful, so text stops growing there.
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        }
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
