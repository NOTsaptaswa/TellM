import Foundation
import Observation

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
