import Foundation
import Observation

/// Builds and holds the app's shared objects (a simple dependency container).
@MainActor
@Observable
final class AppEnvironment {
    let service: MockKitchenService
    let planStore = PlanStore()

    init(service: MockKitchenService) {
        self.service = service
    }

    /// Reads `-failNext loadToday,lockIn` from the launch arguments, so error
    /// states can also be shown straight from the scheme.
    static func live() -> AppEnvironment {
        let raw = UserDefaults.standard.string(forKey: "failNext") ?? ""
        let failures = Set(raw.split(separator: ",").compactMap { FailurePoint(rawValue: String($0)) })
        return AppEnvironment(service: MockKitchenService(failNext: failures))
    }

    static func preview() -> AppEnvironment {
        AppEnvironment(service: MockKitchenService(latency: .milliseconds(300)))
    }
}

/// Plans locked in during this session, plus anything M has learned to handle.
/// Shared so Home, the chat and the plan sheet all show the same progress.
@MainActor
@Observable
final class PlanStore {
    private(set) var plans: [Confirmation] = []
    /// Whether M approves weekday menus on its own. Turned on from the
    /// review screen; turned off (or on) from the Household page.
    private(set) var autoApprovesWeekdays = false

    /// What M has been handed, as short lines for Home.
    var learnedRules: [String] {
        autoApprovesWeekdays ? ["Approves weekday menus automatically"] : []
    }

    func add(_ plan: Confirmation) {
        plans.removeAll { $0.id == plan.id }
        plans.insert(plan, at: 0)
        if plan.learnedRule != nil {
            autoApprovesWeekdays = true
        }
    }

    /// Only affects days ahead: menus already locked stay locked.
    func setAutoApprove(_ isOn: Bool) {
        autoApprovesWeekdays = isOn
    }

    func updateSteps(_ steps: [TrackerStep], for planID: String) {
        guard let index = plans.firstIndex(where: { $0.id == planID }) else { return }
        plans[index].steps = steps
    }

    func plan(id: String) -> Confirmation? {
        plans.first { $0.id == id }
    }
}
