import SwiftUI

/// Sheet for adding or editing a household member and their needs.
struct MemberEditorView: View {
    @State private var viewModel: MemberEditorViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?

    private enum Field { case name, role, need }

    init(viewModel: MemberEditorViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if let error = viewModel.error {
                        ErrorBanner(error: error, actionTitle: nil)
                            .transition(.opacity)
                    }
                    details
                    needsSection
                }
                .padding(20)
                .animation(.snappy, value: viewModel.needs)
                .animation(.snappy, value: viewModel.error)
            }
            .background(Theme.background.ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .disabled(viewModel.isSaving)
                }
                ToolbarItem(placement: .confirmationAction) {
                    if viewModel.isSaving {
                        ProgressView()
                    } else {
                        Button("Save") {
                            Task { if await viewModel.submit() { dismiss() } }
                        }
                        .fontWeight(.semibold)
                        .disabled(!viewModel.canSave)
                    }
                }
            }
            .interactiveDismissDisabled(viewModel.isSaving)
            .onAppear {
                if viewModel.mode == .add { focusedField = .name }
            }
        }
        .tint(Theme.ink)
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.error, trigger: viewModel.error) { _, new in new != nil }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(text: "Who")
            VStack(spacing: 0) {
                TextField("Name", text: $viewModel.name)
                    .textContentType(.name)
                    .focused($focusedField, equals: .name)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .role }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                Divider().padding(.leading, 16)
                TextField("Relation, e.g. Son, Grandfather", text: $viewModel.role)
                    .focused($focusedField, equals: .role)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .need }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
            }
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.cornerSmall, style: .continuous).strokeBorder(Theme.border))
        }
    }

    private var needsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Needs")
            Text("M plans every meal around these and tells the cook.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            if viewModel.needs.isEmpty {
                Text("No special needs yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(viewModel.needs, id: \.self) { need in
                        Button { viewModel.removeNeed(need) } label: {
                            HStack(spacing: 6) {
                                Text(need)
                                Image(systemName: "xmark").font(.caption2.weight(.bold))
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.lavenderInk)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Theme.lavender.opacity(0.18), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(need)
                        .accessibilityHint("Removes this need")
                    }
                }
            }

            HStack(spacing: 8) {
                TextField("Add a need", text: $viewModel.newNeed)
                    .focused($focusedField, equals: .need)
                    .submitLabel(.done)
                    .onSubmit { viewModel.addNeed() }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Theme.surface, in: Capsule())
                    .overlay(Capsule().strokeBorder(Theme.border))
                Button { viewModel.addNeed() } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(CircleIconButtonStyle(size: 44))
                .disabled(viewModel.newNeed.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Add need")
            }

            if !viewModel.availableSuggestions.isEmpty {
                Eyebrow(text: "Quick add")
                    .padding(.top, 4)
                FlowLayout(spacing: 8) {
                    ForEach(viewModel.availableSuggestions, id: \.self) { suggestion in
                        Button { viewModel.addNeed(suggestion) } label: {
                            Label(suggestion, systemImage: "plus")
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Theme.surfaceMuted, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add \(suggestion)")
                    }
                }
            }
        }
    }
}

/// Lays out pills left to right, wrapping onto new lines (no packages needed).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
        }
    }

    private struct Row {
        var indices: [Int] = []
        var y: CGFloat = 0
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].indices.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > width, !rows[rows.count - 1].indices.isEmpty {
                let last = rows[rows.count - 1]
                rows.append(Row(y: last.y + last.height + spacing))
                rows[rows.count - 1].indices = [index]
                rows[rows.count - 1].width = size.width
                rows[rows.count - 1].height = size.height
            } else {
                rows[rows.count - 1].indices.append(index)
                rows[rows.count - 1].width += extra
                rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
            }
        }
        return rows
    }
}
