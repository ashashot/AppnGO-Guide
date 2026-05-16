import SwiftUI
import MapKit
import PhotosUI
import Supabase

struct VenueFormView: View {
    var cities: [City]
    var categories: [Category]
    var onSave: (Venue) -> Void

    private let existingVenue: Venue?

    @Environment(\.dismiss) private var dismiss

    // Basic info
    @State private var name = ""
    @State private var description = ""
    @State private var isPublished = false
    @State private var selectedCityId: UUID?
    @State private var selectedCategoryIds: Set<String> = []

    // Location
    @State private var coordinate: CLLocationCoordinate2D?
    @State private var address = ""
    @State private var showMapPicker = false

    // Ratings
    @State private var hasAuthorRating = false
    @State private var authorRatingLevel = 3
    @State private var hasCleanliness = false
    @State private var cleanlinessLevel = 3

    // Photos (only on creation)
    @State private var logoItem: PhotosPickerItem?
    @State private var logoPreview: UIImage?
    @State private var galleryItems: [PhotosPickerItem] = []
    @State private var galleryPreviews: [UIImage] = []
    @State private var menuItem: PhotosPickerItem?
    @State private var menuPreview: UIImage?

    // State
    @State private var isSaving = false
    @State private var uploadProgress: String?
    @State private var errorMessage: String?

    // MARK: - Init (create)

    init(cities: [City], categories: [Category], onSave: @escaping (Venue) -> Void) {
        self.cities = cities
        self.categories = categories
        self.onSave = onSave
        self.existingVenue = nil
    }

    // MARK: - Init (edit)

    init(venue: Venue, initialCategoryIds: [String], cities: [City], categories: [Category], onSave: @escaping (Venue) -> Void) {
        self.cities = cities
        self.categories = categories
        self.onSave = onSave
        self.existingVenue = venue

        _name = State(initialValue: venue.name)
        _description = State(initialValue: venue.description ?? "")
        _isPublished = State(initialValue: venue.isPublished)
        _selectedCityId = State(initialValue: venue.cityId)
        _selectedCategoryIds = State(initialValue: Set(initialCategoryIds))
        _coordinate = State(initialValue: CLLocationCoordinate2D(latitude: venue.latitude, longitude: venue.longitude))
        _address = State(initialValue: venue.address ?? "")
        _hasAuthorRating = State(initialValue: venue.authorRating != nil)
        _authorRatingLevel = State(initialValue: venue.authorRating ?? 3)
        _hasCleanliness = State(initialValue: venue.cleanlinessRating != nil)
        _cleanlinessLevel = State(initialValue: venue.cleanlinessRating ?? 3)
    }

    private var isEditing: Bool { existingVenue != nil }

    private var canSave: Bool {
        !name.isEmpty && selectedCityId != nil && coordinate != nil && !isSaving
    }

    var body: some View {
        NavigationStack {
            Form {
                basicSection
                locationSection
                citySection
                categoriesSection
                authorRatingSection
                cleanlinessSection
                if !isEditing {
                    photosSection
                }
                visibilitySection

                if let error = errorMessage {
                    Section {
                        Text(error).foregroundStyle(.red).font(.footnote)
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Venue" : "New Venue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(!canSave)
                }
            }
            .overlay {
                if isSaving {
                    ZStack {
                        Color.black.opacity(0.3).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                                .tint(.white)
                            if let progress = uploadProgress {
                                Text(progress).font(.caption).foregroundStyle(.white)
                            }
                        }
                        .padding(24)
                        .background(.regularMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .sheet(isPresented: $showMapPicker) {
                MapPickerView(coordinate: $coordinate, address: $address)
            }
            .onChange(of: logoItem) { loadPreview(item: logoItem) { logoPreview = $0 } }
            .onChange(of: galleryItems) { loadGalleryPreviews() }
            .onChange(of: menuItem) { loadPreview(item: menuItem) { menuPreview = $0 } }
        }
    }

    // MARK: - Sections

    private var basicSection: some View {
        Section("Basic info") {
            TextField("Name *", text: $name)
            TextField("Description", text: $description, axis: .vertical)
                .lineLimit(3...6)
        }
    }

    private var locationSection: some View {
        Section("Location *") {
            Button {
                showMapPicker = true
            } label: {
                HStack {
                    Image(systemName: coordinate == nil ? "mappin.slash" : "mappin.circle.fill")
                        .foregroundStyle(coordinate == nil ? Color.secondary : Color.red)
                    if coordinate == nil {
                        Text("Set on map").foregroundStyle(.primary)
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(address.isEmpty ? "Location set" : address)
                                .foregroundStyle(.primary)
                            if let coord = coordinate {
                                Text(String(format: "%.5f, %.5f", coord.latitude, coord.longitude))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary).font(.caption)
                }
            }
        }
    }

    private var citySection: some View {
        Section("City *") {
            Picker("City", selection: $selectedCityId) {
                Text("— select —").tag(Optional<UUID>.none)
                ForEach(cities) { city in
                    Text(city.name).tag(Optional(city.id))
                }
            }
        }
    }

    private var categoriesSection: some View {
        Section("Categories") {
            if categories.isEmpty {
                Text("No categories yet").foregroundStyle(.secondary)
            } else {
                ForEach(categories) { cat in
                    Button {
                        if selectedCategoryIds.contains(cat.id) {
                            selectedCategoryIds.remove(cat.id)
                        } else {
                            selectedCategoryIds.insert(cat.id)
                        }
                    } label: {
                        HStack {
                            Label(cat.name, systemImage: cat.icon ?? "tag")
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedCategoryIds.contains(cat.id) {
                                Image(systemName: "checkmark").foregroundStyle(.blue)
                            }
                        }
                    }
                }
            }
        }
    }

    private var authorRatingSection: some View {
        Section("My venue rating") {
            Toggle("Set rating", isOn: $hasAuthorRating)
            if hasAuthorRating {
                Picker("Rating", selection: $authorRatingLevel) {
                    ForEach(VenueAuthorRating.allCases, id: \.rawValue) { rating in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(rating.label)
                            Text(rating.hint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(rating.rawValue)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
    }

    private var cleanlinessSection: some View {
        Section("Cleanliness") {
            Toggle("Set cleanliness", isOn: $hasCleanliness)
            if hasCleanliness {
                Picker("Cleanliness", selection: $cleanlinessLevel) {
                    ForEach(CleanlinessRating.allCases, id: \.rawValue) { rating in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(rating.label)
                            Text(rating.hint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .tag(rating.rawValue)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
    }

    private var photosSection: some View {
        Section("Photos") {
            PhotosPicker(selection: $logoItem, matching: .images) {
                HStack {
                    Label("Logo / Cover", systemImage: "photo")
                    Spacer()
                    if let img = logoPreview {
                        Image(uiImage: img)
                            .resizable().scaledToFit()
                            .frame(width: 44, height: 44)
                            .background(Color.gray.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        Image(systemName: "plus.circle").foregroundStyle(.blue)
                    }
                }
            }

            PhotosPicker(selection: $galleryItems, maxSelectionCount: 10, matching: .images) {
                HStack {
                    Label("Gallery (\(galleryItems.count) selected)", systemImage: "photo.on.rectangle")
                    Spacer()
                    Image(systemName: "plus.circle").foregroundStyle(.blue)
                }
            }
            if !galleryPreviews.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(galleryPreviews.enumerated()), id: \.offset) { _, img in
                            Image(uiImage: img)
                                .resizable().scaledToFit()
                                .frame(width: 72, height: 72)
                                .background(Color.gray.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            PhotosPicker(selection: $menuItem, matching: .images) {
                HStack {
                    Label("Menu photo (optional)", systemImage: "menucard")
                    Spacer()
                    if let img = menuPreview {
                        Image(uiImage: img)
                            .resizable().scaledToFit()
                            .frame(width: 44, height: 44)
                            .background(Color.gray.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        Image(systemName: "plus.circle").foregroundStyle(.blue)
                    }
                }
            }
        }
    }

    private var visibilitySection: some View {
        Section("Visibility") {
            Toggle("Published", isOn: $isPublished)
        }
    }

    // MARK: - Save

    private func save() async {
        if isEditing {
            await update()
        } else {
            await create()
        }
    }

    private func create() async {
        guard let cityId = selectedCityId, let coord = coordinate else { return }
        isSaving = true
        errorMessage = nil
        do {
            uploadProgress = "Creating venue…"
            let venue = try await AdminRepository.shared.createVenue(
                cityId: cityId,
                name: name.trimmingCharacters(in: .whitespaces),
                description: description,
                address: address,
                latitude: coord.latitude,
                longitude: coord.longitude,
                authorRating: hasAuthorRating ? authorRatingLevel : nil,
                cleanlinessRating: hasCleanliness ? cleanlinessLevel : nil,
                isPublished: isPublished,
                categoryIds: Array(selectedCategoryIds),
                userId: supabase.auth.currentSession?.user.id.uuidString
            )

            try? await AdminRepository.shared.recalculateVenueRating(venueId: venue.id)

            var sortOrder = 0
            if let img = logoPreview {
                uploadProgress = "Uploading cover…"
                _ = try await ImageService.shared.upload(image: img, entityType: "venue", entityId: venue.id, sortOrder: sortOrder)
                sortOrder += 1
            }
            if !galleryPreviews.isEmpty {
                uploadProgress = "Uploading gallery…"
                let baseOrder = sortOrder
                try await withThrowingTaskGroup(of: Void.self) { group in
                    for (offset, img) in galleryPreviews.enumerated() {
                        group.addTask {
                            _ = try await ImageService.shared.upload(
                                image: img,
                                entityType: "venue",
                                entityId: venue.id,
                                sortOrder: baseOrder + offset
                            )
                        }
                    }
                    try await group.waitForAll()
                }
                sortOrder = baseOrder + galleryPreviews.count
            }
            if let img = menuPreview {
                uploadProgress = "Uploading menu…"
                _ = try await ImageService.shared.upload(image: img, entityType: "menu", entityId: venue.id, sortOrder: 0)
            }

            onSave(venue)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        uploadProgress = nil
        isSaving = false
    }

    private func update() async {
        guard let existing = existingVenue,
              let cityId = selectedCityId,
              let coord = coordinate else { return }
        isSaving = true
        errorMessage = nil
        do {
            uploadProgress = "Saving…"
            let updated = try await AdminRepository.shared.updateVenue(
                id: existing.id,
                cityId: cityId,
                name: name.trimmingCharacters(in: .whitespaces),
                description: description,
                address: address,
                latitude: coord.latitude,
                longitude: coord.longitude,
                authorRating: hasAuthorRating ? authorRatingLevel : nil,
                cleanlinessRating: hasCleanliness ? cleanlinessLevel : nil,
                isPublished: isPublished,
                categoryIds: Array(selectedCategoryIds),
                userId: existing.userId?.uuidString
            )

            try? await AdminRepository.shared.recalculateVenueRating(venueId: existing.id)

            onSave(updated)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        uploadProgress = nil
        isSaving = false
    }

    // MARK: - Preview helpers

    private func loadPreview(item: PhotosPickerItem?, completion: @escaping (UIImage?) -> Void) {
        guard let item else { completion(nil); return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                await MainActor.run { completion(img) }
            }
        }
    }

    private func loadGalleryPreviews() {
        Task {
            var images: [UIImage] = []
            for item in galleryItems {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    images.append(img)
                }
            }
            await MainActor.run { galleryPreviews = images }
        }
    }
}
