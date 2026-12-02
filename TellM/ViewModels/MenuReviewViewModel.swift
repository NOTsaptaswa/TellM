import Foundation
import Observation

/// Reviewing tomorrow's menu: answer a member's request, swap any dish, and
/// lock it in. Owned by Home, so the Home card and the review screen share it.
@MainActor
@Observable
final class MenuReviewViewModel {
    enum LoadState: Equatable {
        case idle, loading, loaded, failed(AppError)
    }

    enum Phase: Equatable {
        case editing
        case locking
        case failed(AppError)
        case locked(Confirmation)
    }

    enum RequestDecision: Equatable {
        case pending, approved, declined
    }

    private(set) var loadState: LoadState = .idle
    private(set) var draft: MenuDraft?
    private(set) var phase: Phase = .editing
    /// The main dish chosen for each meal (starts as M's pick).
    private(set) var dishes: [MealSlot: String] = [:]
    private(set) var requestDecision: RequestDecision = .pending
    var autoApprove = false

    private let service: any KitchenServicing
    private let planStore: PlanStore

    init(service: any KitchenServicing, planStore: PlanStore) {
        self.service = service
        self.planStore = planStore
    }

    // MARK: - Derived state

    var isLocked: Bool { planStore.plan(id: draft?.id ?? "") != nil }
    var lockedPlan: Confirmation? { draft.flatMap { planStore.plan(id: $0.id) } }
    var isLocking: Bool { phase == .locking }

    var error: AppError? {
        if case .failed(let error) = phase { return error }
        return nil
    }

    var canEdit: Bool {
        switch phase {
        case .editing, .failed: true
        case .locking, .locked: false
        }
    }

    /// The dish to show for a meal: the request if approved, else the choice.
    func dish(for meal: DraftMeal) -> String {
        if requestDecision == .approved, let request = draft?.request, request.slot == meal.slot {
            return request.dish.name
        }
        return dishes[meal.slot] ?? meal.dish
    }

    func isRequested(_ meal: DraftMeal) -> Bool {
        requestDecision == .approved && draft?.request?.slot == meal.slot
    }

    func wasSwapped(_ meal: DraftMeal) -> Bool {
        !isRequested(meal) && dish(for: meal) != meal.dish
    }

    /// One line for the Home card.
    var homeSubtitle: String {
        if let request = draft?.request, requestDecision == .pending {
            return "1 request from \(request.memberName)"
        }
        return "3 meals planned around everyone"
    }

    // MARK: - Intents

    func loadIfNeeded() async {
        guard loadState == .idle else { return }
        await load()
    }

    func load() async {
        loadState = .loading
        do {
            let draft = try await service.fetchTomorrowMenu()
            self.draft = draft
            dishes = Dictionary(uniqueKeysWithValues: draft.meals.map { ($0.slot, $0.dish) })
            // Start from the household's current setting, so they never disagree.
            autoApprove = planStore.autoApprovesWeekdays
            loadState = .loaded
        } catch {
            loadState = .failed(AppError(error))
        }
    }

    func decideRequest(_ approve: Bool) {
        guard canEdit else { return }
        requestDecision = approve ? .approved : .declined
    }

    func undoRequestDecision() {
        guard canEdit else { return }
        requestDecision = .pending
    }

    /// Swaps a meal's main dish. Swapping the requested meal un-approves the request.
    func swap(_ slot: MealSlot, to dish: String) {
        guard canEdit else { return }
        if draft?.request?.slot == slot, requestDecision == .approved {
            requestDecision = .declined
        }
        dishes[slot] = dish
    }

    func lockIn() async {
        guard canEdit, let draft else { return }
        phase = .locking
        let submission = MenuSubmission(draftID: draft.id,
                                        dishes: dishes,
                                        approvedRequest: requestDecision == .approved,
                                        autoApprove: autoApprove)
        do {
            let confirmation = try await service.lockMenu(submission)
            planStore.add(confirmation)
            phase = .locked(confirmation)
        } catch {
            phase = .failed(AppError(error))
        }
    }
}
