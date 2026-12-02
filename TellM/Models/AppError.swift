import Foundation

/// Every error the UI can show. Services throw these, and anything
/// unexpected is mapped here so views never deal with raw errors.
enum AppError: Error, Equatable, Sendable {
    case offline
    case server
    case streamInterrupted
    case dataCorrupted
    case unknown

    init(_ error: any Error) {
        switch error {
        case let appError as AppError:
            self = appError
        case is DecodingError:
            self = .dataCorrupted
        case let urlError as URLError:
            self = urlError.code == .notConnectedToInternet ? .offline : .server
        default:
            self = .unknown
        }
    }

    var title: String {
        switch self {
        case .offline: "You're offline"
        case .server: "Oops, that didn't go through"
        case .streamInterrupted: "Lost you there"
        case .dataCorrupted: "Something's off on our side"
        case .unknown: "Something went wrong"
        }
    }

    var message: String {
        switch self {
        case .offline: "Check your connection and give it another go."
        case .server: "M couldn't save that just now. Give it another go?"
        case .streamInterrupted: "M got cut off mid-reply. Want to try again?"
        case .dataCorrupted: "We couldn't read your kitchen's details. Try again in a bit."
        case .unknown: "Give it another go?"
        }
    }

    var symbol: String {
        switch self {
        case .offline: "wifi.slash"
        case .server: "exclamationmark.icloud"
        case .streamInterrupted: "bubble.left.and.exclamationmark.bubble.right"
        case .dataCorrupted: "doc.badge.ellipsis"
        case .unknown: "exclamationmark.triangle"
        }
    }
}
