import SwiftUI

struct CityFormView: View {
    var onSave: (City) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var country = ""
    @State private var sortOrder = 0
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("City") {
                    TextField("Name (e.g. Bali)", text: $name)
                    TextField("Country (e.g. Indonesia)", text: $country)
                    Stepper("Sort order: \(sortOrder)", value: $sortOrder, in: 0...999)
                }

                if let error = errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle("New City")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(name.isEmpty || country.isEmpty || isSaving)
                }
            }
            .overlay { if isSaving { ProgressView() } }
        }
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        do {
            let city = try await AdminRepository.shared.createCity(
                name: name.trimmingCharacters(in: .whitespaces),
                country: country.trimmingCharacters(in: .whitespaces),
                sortOrder: sortOrder
            )
            onSave(city)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isSaving = false
    }
}
