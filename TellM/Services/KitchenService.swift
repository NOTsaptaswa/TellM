import Foundation

/// The single boundary between the app and "M". ViewModels only know this
/// protocol, so the mock can be swapped for a real API client later without
/// touching any screen.
protocol KitchenServicing: Sendable {
    /// What's happening in the kitchen today.
    func fetchToday() async throws -> TodaySnapshot

    /// Sends a message to M. Throws if the message can't be sent; otherwise
    /// returns M's reply as a stream of text.
    func reply(to message: String) async throws -> AsyncThrowingStream<String, Error>

    /// The menu M has planned for tomorrow.
    func fetchTomorrowMenu() async throws -> MenuDraft

    /// Locks tomorrow's menu and returns what M will now do.
    func lockMenu(_ submission: MenuSubmission) async throws -> Confirmation

    /// Adds a household member, or updates one that already exists.
    func saveMember(_ member: Member) async throws

    /// Live updates for a locked plan, resuming from the steps already known.
    func trackProgress(of steps: [TrackerStep]) async -> AsyncThrowingStream<[TrackerStep], Error>
}

/// Points where the mock can be told to fail, to show every error state.
enum FailurePoint: String, CaseIterable, Identifiable, Sendable {
    case loadToday
    case emptyToday
    case sendMessage
    case midReply
    case loadMenu
    case lockIn
    case liveUpdates
    case saveMember

    var id: String { rawValue }

    var label: String {
        switch self {
        case .loadToday: "Loading Today"
        case .emptyToday: "Empty day (no meals)"
        case .sendMessage: "Sending a message"
        case .midReply: "M's reply, halfway"
        case .loadMenu: "Loading tomorrow's menu"
        case .lockIn: "Locking in the menu"
        case .liveUpdates: "Live updates"
        case .saveMember: "Saving a member"
        }
    }
}
