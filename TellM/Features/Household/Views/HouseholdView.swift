import SwiftUI

/// Who M cooks for, and what each person needs. The person who runs the
/// kitchen manages this list: edit anyone's needs, or add someone new.
/// Pushed from Home; shares Home's ViewModel.
struct HouseholdView: View {
    let viewModel: TodayViewModel
    /// Opened from Home's rule pill: scroll straight to "What M handles".
    var showsRules = false
    @State private var editing: EditorItem?

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Who M cooks for")
                        .font(.display)
                        .accessibilityAddTraits(.isHeader)
                    Text("M remembers everyone's needs, so nobody has to repeat them.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                switch viewModel.state {
                case .loaded(let snapshot), .empty(let snapshot):
                    VStack(spacing: 12) {
                        ForEach(snapshot.members) { member in
                            MemberCard(member: member) { editing = EditorItem(member: member) }
                        }
                    }
                    Button { editing = EditorItem(member: nil) } label: {
                        Label("Add member", systemImage: "plus")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .accessibilityHint("Adds someone M cooks for")

                    HandledByMSection()
                        .padding(.top, 12)
                        .id(Self.rulesID)
                case .loading:
                    ProgressView().frame(maxWidth: .infinity)
                case .failed(let error):
                    ErrorBanner(error: error) { Task { await viewModel.load() } }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .onAppear {
            guard showsRules else { return }
            withAnimation(.smooth) { proxy.scrollTo(Self.rulesID, anchor: .top) }
        }
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { item in
            MemberEditorView(viewModel: MemberEditorViewModel(member: item.member) { member in
                try await viewModel.saveMember(member)
            })
        }
    }
}

private extension HouseholdView {
    static let rulesID = "rules"
}

/// Standing decisions the household has handed to M, each one reversible.
/// Turning a rule off only changes days ahead; locked menus stay locked.
private struct HandledByMSection: View {
    @Environment(PlanStore.self) private var planStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("What M handles for you")
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Text("Things you've handed over. Take any of them back here.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Toggle(isOn: Binding(
                get: { planStore.autoApprovesWeekdays },
                set: { isOn in withAnimation(.snappy) { planStore.setAutoApprove(isOn) } }
            )) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Theme.onLavender)
                        .frame(width: 36, height: 36)
                        .background(Theme.lavender, in: Circle())
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Approve weekday menus").font(.headlineRounded)
                        Text("M locks Monday to Friday on its own. Weekends still come to you.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .tint(Theme.lavender)
            .card(padding: 16)
            .sensoryFeedback(.selection, trigger: planStore.autoApprovesWeekdays)
        }
    }
}

/// Which member the editor sheet is for (nil member means "add").
private struct EditorItem: Identifiable {
    let id = UUID()
    let member: Member?
}

/// One person as a card: name, relation, needs, and an Edit button.
private struct MemberCard: View {
    let member: Member
    let edit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                Text(String(member.name.prefix(1)))
                    .font(.titleSerif)
                    .foregroundStyle(Theme.pastel(for: member.name).ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.pastel(for: member.name).fill, in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(member.name).font(.headlineRounded)
                    if !member.role.isEmpty {
                        Text(member.role).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 8)
                Button("Edit", action: edit)
                    .buttonStyle(SecondaryButtonStyle())
                    .accessibilityLabel("Edit \(member.name)")
            }

            if member.needs.isEmpty {
                Text("No special needs")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Eyebrow(text: "Needs")
                    FlowLayout(spacing: 6) {
                        ForEach(member.needs, id: \.self) { need in
                            Text(need)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(Theme.lavenderInk)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Theme.lavender.opacity(0.16), in: Capsule())
                        }
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(member.name) needs: \(member.needs.joined(separator: ", "))")
            }
        }
        .card()
    }
}
