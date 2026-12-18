import SwiftUI

/// The "Tomorrow's menu" flow on one full screen that slides up: review (step 1) turns into Done
/// (step 2) in place after "Looks good", so nobody has to navigate back.
struct MenuSheet: View {
    let viewModel: MenuReviewViewModel
    /// The household, to show who's eating each meal.
    let members: [Member]
    let onClose: () -> Void
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        NavigationStack {
            Group {
                if case .locked(let confirmation) = viewModel.phase {
                    DoneView(viewModel: TrackerViewModel(planID: confirmation.id,
                                                         service: environment.service,
                                                         planStore: environment.planStore),
                             onClose: onClose)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .opacity))
                } else {
                    MenuReviewView(viewModel: viewModel, members: members, onClose: onClose)
                        .transition(.opacity)
                }
            }
            .animation(.smooth(duration: 0.45), value: viewModel.phase)
            .background(Theme.background.ignoresSafeArea())
        }
        .sensoryFeedback(trigger: viewModel.phase) { _, phase in
            switch phase {
            case .locked: .success
            case .failed: .error
            default: nil
            }
        }
    }
}

/// Step 1: tomorrow's three meals, a member's request, and "Looks good".
struct MenuReviewView: View {
    @Bindable var viewModel: MenuReviewViewModel
    let members: [Member]
    let onClose: () -> Void
    @State private var swapping: DraftMeal?

    var body: some View {
        Group {
            switch viewModel.loadState {
            case .idle, .loading:
                ProgressView("Getting tomorrow's menu…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed(let error):
                ErrorBanner(error: error) { Task { await viewModel.load() } }
                    .padding(20)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded:
                if let draft = viewModel.draft {
                    content(draft)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onClose) { Image(systemName: "xmark") }
                    .buttonStyle(CircleIconButtonStyle(size: 32))
                    .disabled(viewModel.isLocking)
                    .accessibilityLabel("Close")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadIfNeeded() }
        .sheet(item: $swapping) { meal in
            SwapSheet(meal: meal, current: viewModel.dish(for: meal)) { dish in
                withAnimation(.snappy) { viewModel.swap(meal.slot, to: dish) }
            }
        }
        .sensoryFeedback(.selection, trigger: viewModel.dishes)
    }

    private func content(_ draft: MenuDraft) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    StepLabel(step: 1, of: 2, title: "Review")
                    Text("Tomorrow's menu")
                        .font(.display)
                        .accessibilityAddTraits(.isHeader)
                    Text(draft.date().formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if let request = draft.request {
                    RequestCard(request: request,
                                decision: viewModel.requestDecision,
                                decide: { approve in withAnimation(.snappy) { viewModel.decideRequest(approve) } },
                                undo: { withAnimation(.snappy) { viewModel.undoRequestDecision() } })
                }

                VStack(spacing: 12) {
                    ForEach(draft.meals) { meal in
                        DraftMealCard(meal: meal,
                                      dish: viewModel.dish(for: meal),
                                      eaters: members.filter { meal.eaters.contains($0.id) }.map(\.name),
                                      badge: viewModel.isRequested(meal) ? "\(draft.request?.memberName ?? "")'s pick"
                                          : viewModel.wasSwapped(meal) ? "Swapped" : nil) {
                            swapping = meal
                        }
                    }
                }

                Toggle(isOn: $viewModel.autoApprove) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Approve weekday menus automatically").font(.body.weight(.medium))
                        Text("M will still ask about guests and special days.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(Theme.lavender)
                .card()
                .accessibilityHint("When on, M locks weekday menus without asking you")
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
            .disabled(viewModel.isLocking)
        }
        .safeAreaInset(edge: .bottom) { footer(draft) }
    }

    private func footer(_ draft: MenuDraft) -> some View {
        VStack(spacing: 10) {
            if let error = viewModel.error {
                ErrorBanner(error: error, actionTitle: nil)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if let request = draft.request, viewModel.requestDecision == .pending {
                Text("\(request.memberName)'s request stays open if you skip it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Button {
                Task { await viewModel.lockIn() }
            } label: {
                HStack(spacing: 10) {
                    if viewModel.isLocking {
                        ProgressView().tint(Theme.onInk)
                    }
                    Text(viewModel.isLocking ? "Locking it in…"
                         : viewModel.error == nil ? "Looks good" : "Try again")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityHint("Locks tomorrow's menu. M briefs Lakshmi and orders groceries.")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Theme.background)
        .overlay(alignment: .top) { Divider() }
        .animation(.snappy, value: viewModel.error)
    }
}

// MARK: - Request

/// A request from another member. A child's request comes here for a yes.
private struct RequestCard: View {
    let request: MemberRequest
    let decision: MenuReviewViewModel.RequestDecision
    let decide: (Bool) -> Void
    let undo: () -> Void

    var body: some View {
        let colors = Theme.pastel(for: request.memberName)
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Text(String(request.memberName.prefix(1)))
                    .font(.headlineRounded)
                    .foregroundStyle(colors.ink)
                    .frame(width: 36, height: 36)
                    .background(colors.fill, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(request.memberName) asks").font(.subheadline.weight(.semibold))
                    Text("\u{201C}\(request.text)\u{201D}").font(.body)
                    Text("\(request.dish.name) · \(request.dish.note ?? "")")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            switch decision {
            case .pending:
                HStack(spacing: 10) {
                    Button("Approve") { decide(true) }
                        .buttonStyle(PrimaryButtonStyle())
                        .accessibilityHint("Makes \(request.dish.name) tomorrow's \(request.slot.label.lowercased())")
                    Button("Keep M's pick") { decide(false) }
                        .buttonStyle(SecondaryButtonStyle())
                }
            case .approved, .declined:
                HStack {
                    Label(decision == .approved ? "Approved for \(request.slot.label.lowercased())" : "Kept M's pick",
                          systemImage: decision == .approved ? "checkmark.circle.fill" : "arrow.uturn.backward.circle")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(decision == .approved ? Theme.live : .secondary)
                    Spacer()
                    Button("Undo", action: undo)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.lavenderInk)
                        .accessibilityHint("Answer \(request.memberName)'s request again")
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.lavender.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.corner, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
            .strokeBorder(Theme.lavender.opacity(0.35)))
    }
}

// MARK: - Meal

/// One planned meal: the dish, sides, how it meets needs, who's eating, Swap.
private struct DraftMealCard: View {
    let meal: DraftMeal
    let dish: String
    let eaters: [String]
    let badge: String?
    let swap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("\(meal.slot.label) · \(meal.time)", systemImage: meal.slot.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if let badge {
                    Chip(text: badge, tone: .lavender)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(dish)
                    .font(.system(.title3, design: .serif, weight: .semibold))
                    .contentTransition(.opacity)
                if dish == meal.dish, !meal.sides.isEmpty {
                    Text("with \(meal.sides.joined(separator: ", ").lowercased())")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                ForEach(meal.checks, id: \.self) { check in
                    Label(check, systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(Theme.live)
                }
            }

            Divider()

            HStack {
                EaterAvatars(names: eaters)
                Spacer()
                Button("Swap", action: swap)
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityLabel("Swap \(meal.slot.label.lowercased())")
                    .accessibilityHint("Shows other dishes that work for everyone")
            }
        }
        .card()
        .accessibilityElement(children: .contain)
    }
}

/// Overlapping initials of who's eating.
private struct EaterAvatars: View {
    let names: [String]

    var body: some View {
        HStack(spacing: -8) {
            ForEach(names, id: \.self) { name in
                let colors = Theme.pastel(for: name)
                Text(String(name.prefix(1)))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(colors.ink)
                    .frame(width: 28, height: 28)
                    .background(colors.fill, in: Circle())
                    .overlay(Circle().strokeBorder(Theme.surface, lineWidth: 2))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Eating: \(names.joined(separator: ", "))")
    }
}

// MARK: - Swap

/// Step 1a: pick another dish. Every option already works for everyone.
private struct SwapSheet: View {
    let meal: DraftMeal
    let current: String
    let pick: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    private var options: [DishOption] {
        [DishOption(name: meal.dish, note: "M's pick", needs: nil)] + meal.alternatives
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(options) { option in
                        Button {
                            pick(option.name)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(option.name).font(.body.weight(.medium)).foregroundStyle(Theme.ink)
                                    if let note = option.note {
                                        Text(note).font(.footnote).foregroundStyle(.secondary)
                                    }
                                    if let needs = option.needs {
                                        Label("Adds \(needs.lowercased()) to the morning order", systemImage: "bag")
                                            .font(.footnote)
                                            .foregroundStyle(Theme.lavenderInk)
                                    }
                                }
                                Spacer()
                                if option.name == current {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(Theme.lavenderInk)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .accessibilityAddTraits(option.name == current ? .isSelected : [])
                    }
                } footer: {
                    Text("Every option works for everyone's needs.")
                }
            }
            .navigationTitle("Swap \(meal.slot.label.lowercased())")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}
