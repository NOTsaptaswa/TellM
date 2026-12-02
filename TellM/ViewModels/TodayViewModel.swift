import Foundation
import Observation

@MainActor
@Observable
final class TodayViewModel {
    enum State {
        case loading
        case loaded(TodaySnapshot)
        /// Loaded fine, but nothing is planned today.
        case empty(TodaySnapshot)
        case failed(AppError)
    }

    private(set) var state: State = .loading
    /// A pull-to-refresh that failed. The old content stays on screen.
    private(set) var refreshError: AppError?

    private let service: any KitchenServicing
    private let planStore: PlanStore
    private var hasLoaded = false

    init(service: any KitchenServicing, planStore: PlanStore) {
        self.service = service
        self.planStore = planStore
    }

    var lockedPlans: [Confirmation] { planStore.plans }

    /// One day in the "This week" strip, and everything its detail page needs.
    struct WeekDay: Identifiable, Hashable {
        /// Where a day is in M's rolling cycle: M drafts every day ahead,
        /// the household reviews tomorrow the evening before, then it's cooked.
        enum Status: Hashable {
            /// Today: being cooked and served.
            case today
            /// Tomorrow, waiting for the household to review.
            case review
            /// Reviewed and locked in.
            case locked
            /// Further ahead: M's draft, reviewed the evening before.
            case draft
            /// Further ahead, and M will approve it on its own (weekday rule).
            case autoApproved
        }

        let id: Int
        let date: Date
        let status: Status
        let meals: [DayMeal]
        /// A plan the user locked in for this day, if any.
        let plan: Confirmation?

        var isToday: Bool { status == .today }

        /// The short line shown in the box.
        var headline: String {
            if let plan { return plan.headline }
            return meals.first { $0.slot == .dinner }?.dishes.first ?? "Not planned"
        }

        /// The evening this day gets reviewed: the day before.
        func reviewDay(calendar: Calendar = .current) -> Date {
            calendar.date(byAdding: .day, value: -1, to: date) ?? date
        }
    }

    /// The next 7 days, starting today, each with its place in the cycle.
    func week(from snapshot: TodaySnapshot, today: Date = .now, calendar: Calendar = .current) -> [WeekDay] {
        let autoApproves = planStore.autoApprovesWeekdays
        return snapshot.week.compactMap { day in
            guard let date = calendar.date(byAdding: .day, value: day.offset, to: today) else { return nil }
            let weekday = calendar.component(.weekday, from: date)
            let plan = day.offset == 0 ? nil : planStore.plans.first { $0.weekday == weekday }
            let status: WeekDay.Status =
                if day.offset == 0 { .today }
                else if plan != nil { .locked }
                else if day.offset == 1 { .review }
                else if autoApproves, !Self.isWeekend(weekday) { .autoApproved }
                else { .draft }
            return WeekDay(id: day.offset, date: date, status: status, meals: day.meals, plan: plan)
        }
    }

    /// Saturday or Sunday, whatever the region's own weekend is, so the
    /// "weekday menus" rule means the same thing everywhere.
    private static func isWeekend(_ weekday: Int) -> Bool {
        weekday == 1 || weekday == 7
    }

    /// Live version of a day, so its page updates when a plan progresses.
    func day(id: Int) -> WeekDay? {
        switch state {
        case .loaded(let snapshot), .empty(let snapshot): week(from: snapshot).first { $0.id == id }
        case .loading, .failed: nil
        }
    }

    /// Everyone in the household, for showing who eats each meal.
    var members: [Member] {
        switch state {
        case .loaded(let snapshot), .empty(let snapshot): snapshot.members
        case .loading, .failed: []
        }
    }

    /// "Good evening, Ananya", changing with the time of day. Just the
    /// greeting until the household has loaded.
    func greeting(at date: Date = .now, calendar: Calendar = .current) -> String {
        let part = switch calendar.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        default: "Good evening"
        }
        guard let name = members.first?.name else { return part }
        return "\(part), \(name)"
    }

    /// Things the user handed over to M in this session.
    var learnedRules: [String] { planStore.learnedRules }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load()
    }

    func load() async {
        state = .loading
        refreshError = nil
        do {
            let snapshot = try await service.fetchToday()
            state = snapshot.todayMeals.isEmpty ? .empty(snapshot) : .loaded(snapshot)
            hasLoaded = true
        } catch {
            state = .failed(AppError(error))
        }
    }

    /// Pull to refresh: keeps what's on screen if it fails.
    func refresh() async {
        guard hasLoaded else { return await load() }
        refreshError = nil
        do {
            let snapshot = try await service.fetchToday()
            state = snapshot.todayMeals.isEmpty ? .empty(snapshot) : .loaded(snapshot)
        } catch {
            refreshError = AppError(error)
        }
    }

    func dismissRefreshError() {
        refreshError = nil
    }

    /// Saves a new or edited member, then updates the screen. Throws on
    /// failure so the editor can stay open and show the error.
    func saveMember(_ member: Member) async throws {
        try await service.saveMember(member)
        updateSnapshot { snapshot in
            if let index = snapshot.members.firstIndex(where: { $0.id == member.id }) {
                snapshot.members[index] = member
            } else {
                snapshot.members.append(member)
            }
        }
    }

    private func updateSnapshot(_ change: (inout TodaySnapshot) -> Void) {
        switch state {
        case .loaded(var snapshot):
            change(&snapshot)
            state = .loaded(snapshot)
        case .empty(var snapshot):
            change(&snapshot)
            state = .empty(snapshot)
        case .loading, .failed:
            break
        }
    }
}
