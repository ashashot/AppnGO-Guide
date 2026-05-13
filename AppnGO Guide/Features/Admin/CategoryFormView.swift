import SwiftUI

struct CategoryFormView: View {
    var onSave: (Category) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var slug = ""
    @State private var name = ""
    @State private var icon = ""
    @State private var sortOrder = 0
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Category") {
                    TextField("Slug / ID (e.g. restaurant)", text: $slug)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    TextField("Name (e.g. Restaurant)", text: $name)
                    TextField("SF Symbol (e.g. fork.knife)", text: $icon)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                    Stepper("Sort order: \(sortOrder)", value: $sortOrder, in: 0...999)
                }

                if !icon.isEmpty {
                    Section("Preview") {
                        Label(name.isEmpty ? slug : name, systemImage: icon.isEmpty ? "tag" : icon)
                    }
                }

                if let error = errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle("New Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(slug.isEmpty || name.isEmpty || isSaving)
                }
            }
            .overlay { if isSaving { ProgressView() } }
        }
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        do {
            let cat = try await AdminRepository.shared.createCategory(
                id: slug.trimmingCharacters(in: .whitespaces),
                name: name.trimmingCharacters(in: .whitespaces),
                icon: icon.nilIfEmpty,
                sortOrder: sortOrder
            )
            onSave(cat)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
