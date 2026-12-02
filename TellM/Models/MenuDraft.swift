import Foundation

/// The menu M plans for tomorrow, sent to the person who runs the kitchen
/// for a quick review: "aaj khane mein kya hai", answered the evening before.
struct MenuDraft: Codable, Identifiable, Sendable {
    let id: String
    /// Days from today (1 = tomorrow). The date always comes from the real calendar.
    let dayOffset: Int
    let meals: [DraftMeal]
    /// A request from another household member, if any.
    let request: MemberRequest?
    /// The rule the user can turn on to hand this decision to M.
    let autoApproveRule: String

    func date(from today: Date = .now, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: dayOffset, to: calendar.startOfDay(for: today)) ?? today
    }

    func meal(_ slot: MealSlot) -> DraftMeal? {
        meals.first { $0.slot == slot }
    }
}

/// One meal M has planned: its main dish, sides, who's eating, and how it
/// meets everyone's needs. `alternatives` have already been checked by M.
struct DraftMeal: Codable, Hashable, Identifiable, Sendable {
    var id: MealSlot { slot }
    let slot: MealSlot
    let time: String
    let dish: String
    let sides: [String]
    let eaters: [String]
    /// How this meal meets people's needs, e.g. "No chilli for Riya".
    let checks: [String]
    let alternatives: [DishOption]
}

/// A dish M can swap in. Anything it needs is added to the grocery order.
struct DishOption: Codable, Hashable, Identifiable, Sendable {
    var id: String { name }
    let name: String
    let note: String?
    /// e.g. "Paneer", added to the morning grocery order if picked.
    let needs: String?
}

/// Something another member asked for. Whether it needs a yes depends on
/// that person's say; here a child's request comes to the person in charge.
struct MemberRequest: Codable, Hashable, Sendable {
    let memberID: String
    let memberName: String
    let text: String
    let slot: MealSlot
    let dish: DishOption
}

/// What the user sends back when they lock the menu.
struct MenuSubmission: Sendable {
    let draftID: String
    /// Final main dish for each meal.
    let dishes: [MealSlot: String]
    let approvedRequest: Bool
    let autoApprove: Bool
}
