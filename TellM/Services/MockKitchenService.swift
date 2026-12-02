import Foundation

/// Stands in for M's backend. Reads mock data from local JSON, adds realistic
/// delays, streams replies word by word, and can be told to fail once at any
/// `FailurePoint` so every error state can be shown.
///
/// It is an `actor`, so the "fail next" flags are safe to change from the UI
/// while a request is running.
actor MockKitchenService: KitchenServicing {
    private var pendingFailures: Set<FailurePoint>
    private let latency: Duration

    init(failNext: Set<FailurePoint> = [], latency: Duration = .milliseconds(700)) {
        self.pendingFailures = failNext
        self.latency = latency
    }

    /// Makes the next call that reaches `point` fail. Fails once, so "try again" works.
    func failNext(_ point: FailurePoint) {
        pendingFailures.insert(point)
    }

    // MARK: - KitchenServicing

    func fetchToday() async throws -> TodaySnapshot {
        try await Task.sleep(for: latency)
        if consume(.loadToday) { throw AppError.offline }

        let snapshot = try load("today", as: TodaySnapshot.self)
        return consume(.emptyToday) ? snapshot.withoutMeals() : snapshot
    }

    func reply(to message: String) async throws -> AsyncThrowingStream<String, Error> {
        try await Task.sleep(for: latency / 2)
        if consume(.sendMessage) { throw AppError.offline }

        let breaksHalfway = consume(.midReply)
        let text = script(for: message)
        let wordDelay = latency / 12

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let words = text.split(separator: " ")
                    for (index, word) in words.enumerated() {
                        try await Task.sleep(for: wordDelay)
                        if breaksHalfway && index == words.count / 2 {
                            throw AppError.streamInterrupted
                        }
                        let isLast = index == words.count - 1
                        continuation.yield(isLast ? String(word) : "\(word) ")
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            // Leaving the screen cancels the stream, which stops the work above.
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func fetchTomorrowMenu() async throws -> MenuDraft {
        try await Task.sleep(for: latency)
        if consume(.loadMenu) { throw AppError.offline }
        return try load("tomorrow", as: MenuDraft.self)
    }

    func lockMenu(_ submission: MenuSubmission) async throws -> Confirmation {
        try await Task.sleep(for: latency * 1.5)
        if consume(.lockIn) { throw AppError.server }

        let draft = try load("tomorrow", as: MenuDraft.self)
        guard draft.id == submission.draftID else { throw AppError.server }
        let date = draft.date()

        // Build the locked meals, and collect anything the chosen dishes need.
        var extras: [String] = []
        let meals: [DayMeal] = draft.meals.map { meal in
            let chosen = submission.dishes[meal.slot] ?? meal.dish
            let requested = submission.approvedRequest && draft.request?.slot == meal.slot
                ? draft.request?.dish : nil
            let option = requested ?? meal.alternatives.first { $0.name == chosen }
            if let needs = option?.needs { extras.append(needs) }
            return DayMeal(slot: meal.slot, status: nil, time: meal.time,
                           dishes: [requested?.name ?? chosen] + (requested == nil ? meal.sides : []),
                           eaters: meal.eaters,
                           note: requested.map { "\(draft.request?.memberName ?? "")'s pick · \($0.note ?? "")" }
                               ?? meal.checks.first)
        }

        return Confirmation(
            id: draft.id,
            title: "Tomorrow's menu",
            when: date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
            weekday: Calendar.current.component(.weekday, from: date),
            meals: meals,
            learnedRule: submission.autoApprove ? draft.autoApproveRule : nil,
            steps: [
                TrackerStep(id: "locked", title: "Menu locked",
                            detail: "Breakfast, lunch and dinner for \(date.formatted(.dateTime.weekday(.wide)))",
                            doneNote: nil, state: .done),
                TrackerStep(id: "briefed", title: "Lakshmi briefed",
                            detail: "Tomorrow's menu and everyone's needs",
                            doneNote: "No chilli for Riya, soft and low salt for Dadi, less oil for Rohan.",
                            state: .upcoming),
                TrackerStep(id: "groceries", title: extras.isEmpty ? "Groceries checked" : "Groceries added",
                            detail: extras.isEmpty ? "Everything's already in the kitchen"
                                : "\(extras.joined(separator: ", ").lowercased().capitalizedFirst) in the 7 am order",
                            doneNote: nil, state: .upcoming),
                TrackerStep(id: "cook", title: "Lakshmi confirmed",
                            detail: "Waiting for her to say yes",
                            doneNote: "\u{201C}Will be there by 7.\u{201D}",
                            state: .upcoming),
            ]
        )
    }

    func saveMember(_ member: Member) async throws {
        try await Task.sleep(for: latency)
        if consume(.saveMember) { throw AppError.server }
    }

    func trackProgress(of steps: [TrackerStep]) async -> AsyncThrowingStream<[TrackerStep], Error> {
        let dropsConnection = consume(.liveUpdates)
        let stepDelay = latency * 2.5

        return AsyncThrowingStream { continuation in
            let task = Task {
                var current = steps
                var finishedThisRun = 0
                do {
                    for index in current.indices where current[index].state != .done {
                        current[index].state = .inProgress
                        continuation.yield(current)
                        try await Task.sleep(for: stepDelay)
                        if dropsConnection && finishedThisRun == 1 {
                            throw AppError.offline
                        }
                        current[index].state = .done
                        finishedThisRun += 1
                        continuation.yield(current)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: - Helpers

    private func consume(_ point: FailurePoint) -> Bool {
        pendingFailures.remove(point) != nil
    }

    private func load<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
            throw AppError.dataCorrupted
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            throw AppError.dataCorrupted
        }
    }

    /// A tiny keyword matcher standing in for M's AI.
    private func script(for message: String) -> String {
        let text = message.lowercased()
        let guestWords = ["guest", "parents", "coming over", "visiting", "dinner for"]
        let restockWords = ["out of", "ran out", "run out", "finished", "need more"]

        if guestWords.contains(where: text.contains) {
            return "Got it. I'll plan around them, keep everyone's needs in mind, and send the menu for your review the evening before."
        }
        if restockWords.contains(where: text.contains) {
            return "Done. I've added it to tomorrow morning's order, so it'll be there by 7 am. Nothing for you to do."
        }
        return "Hmm, I didn't quite catch that. I'm best with things like guests coming over, changing a meal or running low on something."
    }
}

private extension String {
    /// "spinach, pasta" → "Spinach, pasta"
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
