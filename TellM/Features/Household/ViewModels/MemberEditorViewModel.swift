import Foundation
import Observation

/// Adding or editing one household member. Works on a draft, so nothing
/// changes until Save succeeds; if saving fails the sheet stays open.
@MainActor
@Observable
final class MemberEditorViewModel {
    enum Mode { case add, edit }

    let mode: Mode
    var name: String
    var role: String
    private(set) var needs: [String]
    var newNeed = ""
    private(set) var isSaving = false
    private(set) var error: AppError?

    /// Common needs, one tap to add.
    let suggestions = ["Low salt", "No chilli", "Less oil", "Low sugar", "No onion, garlic", "Jain", "Soft food"]

    private let id: String
    private let original: Member?
    private let save: (Member) async throws -> Void

    init(member: Member?, save: @escaping (Member) async throws -> Void) {
        self.mode = member == nil ? .add : .edit
        self.id = member?.id ?? UUID().uuidString
        self.original = member
        self.name = member?.name ?? ""
        self.role = member?.role ?? ""
        self.needs = member?.needs ?? []
        self.save = save
    }

    var title: String { mode == .add ? "Add member" : "Edit \(original?.name ?? "")" }

    private var draft: Member {
        Member(id: id,
               name: name.trimmingCharacters(in: .whitespacesAndNewlines),
               role: role.trimmingCharacters(in: .whitespacesAndNewlines),
               needs: needs)
    }

    var canSave: Bool {
        !isSaving && !draft.name.isEmpty && draft != original
    }

    /// Suggestions not already added.
    var availableSuggestions: [String] {
        suggestions.filter { suggestion in !needs.contains { $0.caseInsensitiveCompare(suggestion) == .orderedSame } }
    }

    // MARK: - Intents

    func addNeed(_ text: String? = nil) {
        let need = (text ?? newNeed).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !need.isEmpty,
              !needs.contains(where: { $0.caseInsensitiveCompare(need) == .orderedSame })
        else {
            if text == nil { newNeed = "" }
            return
        }
        needs.append(need)
        if text == nil { newNeed = "" }
    }

    func removeNeed(_ need: String) {
        needs.removeAll { $0 == need }
    }

    /// Returns true when saved, so the view can close.
    func submit() async -> Bool {
        guard canSave else { return false }
        isSaving = true
        error = nil
        defer { isSaving = false }
        do {
            try await save(draft)
            return true
        } catch {
            self.error = AppError(error)
            return false
        }
    }
}
