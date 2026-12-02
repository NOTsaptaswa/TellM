import Foundation
import Observation

@MainActor
@Observable
final class TrackerViewModel {
    private(set) var plan: Confirmation?
    /// Live updates dropped. The plan itself is still locked in.
    private(set) var connectionError: AppError?
    private(set) var isTracking = false

    private let service: any KitchenServicing
    private let planStore: PlanStore

    init(planID: String, service: any KitchenServicing, planStore: PlanStore) {
        self.service = service
        self.planStore = planStore
        self.plan = planStore.plan(id: planID)
    }

    var completedCount: Int { plan?.completedCount ?? 0 }

    /// Starts (or resumes) live updates. Safe to call again after an error.
    func startTracking() async {
        guard let plan, !plan.isComplete, !isTracking else { return }
        isTracking = true
        connectionError = nil
        defer { isTracking = false }

        do {
            let updates = await service.trackProgress(of: plan.steps)
            for try await steps in updates {
                self.plan?.steps = steps
                planStore.updateSteps(steps, for: plan.id)
            }
        } catch is CancellationError {
            // Left the screen. Progress so far is already saved in the store.
        } catch {
            connectionError = AppError(error)
        }
    }
}
