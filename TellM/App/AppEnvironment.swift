import Foundation
import Observation

/// Builds and holds the app's shared objects (a simple dependency container).
@MainActor
@Observable
final class AppEnvironment {
    let service: MockKitchenService
    let planStore = PlanStore()

    init(service: MockKitchenService) {
        self.service = service
    }

    /// Reads `-failNext lockIn` from the launch arguments, so error states can
    /// be shown straight from the scheme. Several points can go in one line
    /// (`-failNext loadMenu,lockIn`) or in separate `-failNext` lines.
    static func live() -> AppEnvironment {
        AppEnvironment(service: MockKitchenService(failNext: failurePoints(in: ProcessInfo.processInfo.arguments)))
    }

    /// Every value that follows a `-failNext` argument, split on commas.
    /// Unknown words are ignored.
    static func failurePoints(in arguments: [String]) -> Set<FailurePoint> {
        var points: Set<FailurePoint> = []
        for (index, argument) in arguments.enumerated() {
            // Accepts "-failNext lockIn" as one argument, or "-failNext" then "lockIn".
            let parts = argument.split(separator: " ", maxSplits: 1).map(String.init)
            guard parts.first == "-failNext" else { continue }
            let value = parts.count > 1 ? parts[1]
                : arguments.indices.contains(index + 1) ? arguments[index + 1] : ""
            for word in value.split(separator: ",") {
                if let point = FailurePoint(rawValue: word.trimmingCharacters(in: .whitespaces)) {
                    points.insert(point)
                }
            }
        }
        return points
    }

    static func preview() -> AppEnvironment {
        AppEnvironment(service: MockKitchenService(latency: .milliseconds(300)))
    }
}
