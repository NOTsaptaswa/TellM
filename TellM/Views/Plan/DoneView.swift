import SwiftUI

/// Opened from Home to check on a plan that's already locked in.
struct ProgressSheet: View {
    let planID: String
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        DoneView(viewModel: TrackerViewModel(planID: planID,
                                             service: environment.service,
                                             planStore: environment.planStore),
                 onClose: { dismiss() })
            .presentationDragIndicator(.visible)
            .presentationBackground(Theme.background)
    }
}

/// Step 3: the plan is locked in, and M's progress updates live.
struct DoneView: View {
    @State private var viewModel: TrackerViewModel
    let onClose: () -> Void

    init(viewModel: TrackerViewModel, onClose: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onClose = onClose
    }

    var body: some View {
        Group {
            if let plan = viewModel.plan {
                content(for: plan)
            } else {
                VStack(spacing: 16) {
                    ErrorBanner(error: .dataCorrupted, actionTitle: "Close") { onClose() }
                }
                .padding(20)
            }
        }
        .task { await viewModel.startTracking() }
        .sensoryFeedback(.success, trigger: viewModel.completedCount)
    }

    private func content(for plan: Confirmation) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    StepLabel(step: 2, of: 2, title: "Done")
                    Text(plan.isComplete ? "All sorted." : "Locked in.")
                        .font(.display)
                        .contentTransition(.opacity)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(plan.title) · \(plan.when). Nothing else needed from you.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if let error = viewModel.connectionError {
                    ErrorBanner(title: "Live updates paused",
                                message: "Your plan's still locked in. \(error.message)",
                                symbol: error.symbol,
                                actionTitle: "Reconnect") {
                        Task { await viewModel.startTracking() }
                    }
                }

                VStack(spacing: 0) {
                    ForEach(Array(plan.steps.enumerated()), id: \.element.id) { index, step in
                        TimelineRow(step: step,
                                    isLast: index == plan.steps.count - 1,
                                    isPaused: viewModel.connectionError != nil)
                    }
                }
                .card()
                .animation(.snappy, value: plan.steps)

                if let rule = plan.learnedRule {
                    Text("From now on, M \(rule.prefix(1).lowercased() + rule.dropFirst()).")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(Theme.lavenderInk)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 32)
            .padding(.bottom, 20)
        }
        .safeAreaInset(edge: .bottom) {
            Button("Done") { onClose() }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityHint("Back to home. M keeps working on this.")
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
        }
    }
}

private struct TimelineRow: View {
    let step: TrackerStep
    let isLast: Bool
    let isPaused: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 0) {
                indicator.frame(width: 24, height: 24)
                if !isLast {
                    Rectangle()
                        .fill(step.state == .done ? Theme.ink : Theme.border)
                        .frame(width: 2)
                        .frame(maxHeight: .infinity)
                        .padding(.vertical, 4)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(step.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(step.state == .upcoming ? .secondary : .primary)
                Text(step.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if step.state == .done, let note = step.doneNote {
                    Text(note)
                        .font(.footnote)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.bottom, isLast ? 0 : 20)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([step.title, stateText, step.detail, step.state == .done ? step.doneNote : nil]
            .compactMap { $0 }.joined(separator: ". "))
    }

    @ViewBuilder
    private var indicator: some View {
        switch step.state {
        case .done:
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Theme.ink)
                .transition(.scale.combined(with: .opacity))
        case .inProgress where isPaused:
            Image(systemName: "pause.circle")
                .font(.title3)
                .foregroundStyle(.secondary)
        case .inProgress:
            ProgressView()
        case .upcoming:
            Circle()
                .strokeBorder(Theme.border, lineWidth: 2)
                .padding(3)
        }
    }

    private var stateText: String {
        switch step.state {
        case .done: "Done"
        case .inProgress: isPaused ? "Paused" : "In progress"
        case .upcoming: "Up next"
        }
    }
}
