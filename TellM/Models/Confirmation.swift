import Foundation

/// A locked-in plan and the live status of what M is doing for it.
struct Confirmation: Hashable, Identifiable, Sendable {
    let id: String
    let title: String
    let when: String
    /// Calendar weekday the plan is for (1 = Sunday … 7 = Saturday).
    let weekday: Int
    /// The meals that were locked in, shown on the day's page.
    let meals: [DayMeal]
    let learnedRule: String?
    var steps: [TrackerStep]

    var completedCount: Int { steps.filter { $0.state == .done }.count }
    var isComplete: Bool { completedCount == steps.count }

    /// Short line for the week strip, e.g. the dinner dish.
    var headline: String {
        meals.first { $0.slot == .dinner }?.dishes.first ?? title
    }
}

struct TrackerStep: Hashable, Identifiable, Sendable {
    enum State: Hashable, Sendable {
        case upcoming, inProgress, done
    }

    let id: String
    let title: String
    let detail: String
    /// Shown once the step is done, e.g. how M sorted out a snag.
    let doneNote: String?
    var state: State
}
