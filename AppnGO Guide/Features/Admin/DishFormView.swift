import SwiftUI
import PhotosUI

struct DishFormView: View {
    let venueId: UUID
    var onSave: (Dish) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var description = ""
    @State private var authorRating: Double = 8
    @State private var hasRating = true
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var photoPreviews: [UIImage] = []
    @State private var isSaving = false
    @State private var uploadProgress: String?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Dish") {
                    TextField("Name *", text: $name)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(2...5)
                }

                Section("Rating") {
                    Toggle("Set author rating", isOn: $hasRating)
                    if hasRating {
                        HStack {
                            Text("\(Int(authorRating))")
                                .monospacedDigit()
                                .frame(width: 28)
                            Slider(value: $authorRating, in: 1...10, step: 1)
                        }
                    }
                }

                Section("Photos") {
                    PhotosPicker(selection: $photoItems, maxSelectionCount: 5, matching: .images) {
                        HStack {
                            Label("Add photos (\(photoItems.count) selected)", systemImage: "photo.on.rectangle")
                            Spacer()
                            Image(systemName: "plus.circle").foregroundStyle(.blue)
                        }
                    }
                    if !photoPreviews.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(photoPreviews.enumerated()), id: \.offset) { _, img in
                                    Image(uiImage: img)
                                        .resizable().scaledToFill()
                                        .frame(width: 72, height: 72)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                if let error = errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle("New Dish")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(name.isEmpty || isSaving)
                }
            }
            .overlay {
                if isSaving {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView().tint(.white)
                            if let p = uploadProgress {
                                Text(p).font(.caption).foregroundStyle(.white)
                            }
                        }
                        .padding(24)
                        .background(.regularMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .onChange(of: photoItems) { loadPreviews() }
        }
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        do {
            uploadProgress = "Creating dish…"
            let dish = try await AdminRepository.shared.createDish(
                venueId: venueId,
                name: name.trimmingCharacters(in: .whitespaces),
                description: description,
                authorRating: hasRating ? authorRating : nil
            )
            if !photoPreviews.isEmpty {
                uploadProgress = "Uploading photos…"
                for (i, img) in photoPreviews.enumerated() {
                    _ = try await ImageService.shared.upload(image: img, entityType: "dish", entityId: dish.id, sortOrder: i)
                }
            }
            // Recalculate venue rating after dish is added
            try? await AdminRepository.shared.recalculateVenueRating(venueId: venueId)

            onSave(dish)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        uploadProgress = nil
        isSaving = false
    }

    private func loadPreviews() {
        Task {
            var images: [UIImage] = []
            for item in photoItems {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    images.append(img)
                }
            }
            await MainActor.run { photoPreviews = images }
        }
    }
}
