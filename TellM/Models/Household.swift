import Foundation

/// Someone M cooks for, and what they need.
/// The person who runs the kitchen edits everyone's details.
struct Member: Codable, Hashable, Identifiable, Sendable {
    let id: String
    var name: String
    var role: String
    var needs: [String]
}

enum CookStatus: String, Codable, Sendable {
    case onTheWay, cooking, done, off
}

struct Cook: Codable, Hashable, Sendable {
    let name: String
    let status: CookStatus
    let detail: String

    var headline: String {
        switch status {
        case .onTheWay: "\(name) is on the way"
        case .cooking: "\(name) is cooking"
        case .done: "\(name) is done for today"
        case .off: "\(name) is off today"
        }
    }
}

struct Dish: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let note: String?
}

enum MealSlot: String, Codable, CaseIterable, Sendable {
    case breakfast, lunch, dinner

    var label: String {
        switch self {
        case .breakfast: "Breakfast"
        case .lunch: "Lunch"
        case .dinner: "Dinner"
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: "sunrise"
        case .lunch: "sun.max"
        case .dinner: "moon.stars"
        }
    }
}

enum MealStatus: String, Codable, Sendable {
    case served, cooking, upcoming
}

/// One meal on one day: what's cooking, when, and who's eating.
struct DayMeal: Codable, Hashable, Identifiable, Sendable {
    var id: MealSlot { slot }
    let slot: MealSlot
    /// Only set for today's meals.
    var status: MealStatus?
    let time: String
    let dishes: [String]
    /// IDs of household members eating this meal.
    let eaters: [String]
    /// Anything M is handling for this meal, e.g. "Riya's packed, no chilli".
    let note: String?
}

extension DayMeal {
    /// This meal's time ("7:30 am") on the given day.
    func date(on day: Date, calendar: Calendar = .current) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "h:mm a"
        guard let parsed = formatter.date(from: time) else { return nil }
        let parts = calendar.dateComponents([.hour, .minute], from: parsed)
        return calendar.date(bySettingHour: parts.hour ?? 0, minute: parts.minute ?? 0, second: 0, of: day)
    }
}

/// The plan for one day. `offset` is days from today (0 = today).
struct DayPlan: Codable, Hashable, Identifiable, Sendable {
    var id: Int { offset }
    let offset: Int
    let meals: [DayMeal]

    var dinner: String {
        meals.first { $0.slot == .dinner }?.dishes.joined(separator: ", ") ?? ""
    }
}

/// Something in the fridge or pantry that M keeps track of.
struct PantryItem: Codable, Hashable, Identifiable, Sendable {
    var id: String { name }
    let name: String
    /// How much is left, from 0 (empty) to 1 (full).
    let level: Double
    /// e.g. "Use today". Shown for things about to go off.
    let note: String?

    var isLow: Bool { level < 0.25 }
}

struct Pantry: Codable, Hashable, Sendable {
    let items: [PantryItem]
    /// When M will next restock, e.g. "6 pm".
    let reorderAt: String

    var lowCount: Int { items.filter(\.isLow).count }
}

/// The next grocery order M has placed.
struct GroceryDelivery: Codable, Hashable, Sendable {
    enum Stage: Int, Codable, CaseIterable, Sendable {
        case ordered, packed, delivered

        var label: String {
            switch self {
            case .ordered: "Ordered"
            case .packed: "Packed"
            case .delivered: "Delivered"
            }
        }
    }

    let arrives: String
    let items: [String]
    let total: Int
    let stage: Stage
}

/// Everything Home needs, loaded from `today.json`.
struct TodaySnapshot: Codable, Sendable {
    let cook: Cook
    var members: [Member]
    let week: [DayPlan]
    let pantry: Pantry
    let groceries: GroceryDelivery

    /// Today's meals, the first day of the week.
    var todayMeals: [DayMeal] { week.first?.meals ?? [] }

    /// The meal happening now, else the next one coming up, else (late at
    /// night, everything served) the last meal of the day.
    var currentMeal: DayMeal? {
        todayMeals.first { $0.status == .cooking }
            ?? todayMeals.first { $0.status == .upcoming }
            ?? todayMeals.last
    }

    /// How long before a meal the cook starts, and how long after its time
    /// it still counts as being served.
    static let cookingLead: TimeInterval = 60 * 60
    static let servingTail: TimeInterval = 30 * 60

    /// Today's meals with their status worked out from the clock, so the card
    /// follows the day: breakfast cooks in the morning, lunch at midday,
    /// dinner in the evening. The cook's status follows the meals.
    func live(at now: Date = .now, calendar: Calendar = .current) -> TodaySnapshot {
        guard let today = week.first else { return self }
        let meals = today.meals.map { meal -> DayMeal in
            guard let time = meal.date(on: now, calendar: calendar) else { return meal }
            var meal = meal
            meal.status = if now >= time.addingTimeInterval(Self.servingTail) { .served }
                else if now >= time.addingTimeInterval(-Self.cookingLead) { .cooking }
                else { .upcoming }
            return meal
        }
        let cookStatus: CookStatus = if meals.contains(where: { $0.status == .cooking }) { .cooking }
            else if meals.allSatisfy({ $0.status == .served }) { .done }
            else { .onTheWay }
        return TodaySnapshot(cook: Cook(name: cook.name, status: cookStatus, detail: cook.detail),
                             members: members,
                             week: [DayPlan(offset: today.offset, meals: meals)] + week.dropFirst(),
                             pantry: pantry, groceries: groceries)
    }

    func withoutMeals() -> TodaySnapshot {
        TodaySnapshot(cook: cook, members: members,
                      week: week.map { DayPlan(offset: $0.offset, meals: $0.offset == 0 ? [] : $0.meals) },
                      pantry: pantry, groceries: groceries)
    }

    /// Shape-only data for the loading skeleton (rendered redacted).
    static let placeholder = TodaySnapshot(
        cook: Cook(name: "Lakshmi", status: .cooking, detail: "In the kitchen since 6:40 pm"),
        members: [Member(id: "p", name: "Ananya", role: "Runs the kitchen", needs: [])],
        week: [DayPlan(offset: 0, meals: MealSlot.allCases.map {
            DayMeal(slot: $0, status: .upcoming, time: "8:00 pm", dishes: ["Dal tadka", "Jeera rice"], eaters: [], note: nil)
        })],
        pantry: Pantry(items: [PantryItem(name: "Milk", level: 0.2, note: nil),
                               PantryItem(name: "Paneer", level: 0.5, note: nil),
                               PantryItem(name: "Spinach", level: 0.6, note: nil)],
                       reorderAt: "6 pm"),
        groceries: GroceryDelivery(arrives: "Tomorrow, 7 am", items: ["Milk", "Curd"], total: 420, stage: .ordered)
    )
}
