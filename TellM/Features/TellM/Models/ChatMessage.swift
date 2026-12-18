import Foundation

struct ChatMessage: Identifiable, Equatable, Sendable {
    enum Author: Sendable {
        case you, m
    }

    enum Status: Equatable, Sendable {
        case sending
        case sent
        case streaming
        case failed(AppError)
    }

    let id: UUID
    let author: Author
    var text: String
    var status: Status
    /// For M's replies: the message it is answering, so a failed reply can be retried.
    var replyTo: UUID?

    init(id: UUID = UUID(), author: Author, text: String, status: Status,
         replyTo: UUID? = nil) {
        self.id = id
        self.author = author
        self.text = text
        self.status = status
        self.replyTo = replyTo
    }

    var isFailed: Bool {
        if case .failed = status { return true }
        return false
    }
}
