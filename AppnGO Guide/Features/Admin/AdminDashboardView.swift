import SwiftUI
import PhotosUI

@Observable
final class AdminDashboardViewModel {
    var cities: [City] = []
    var categories: [Category] = []
    var venues: [Venue] = []
    var isLoading = false
    var error: String?

    func load() async {
        isLoading = true
        error = nil
        do {
            async let c = VenueRepository.shared.fetchCities()
            async let cats = VenueRepository.shared.fetchCategories()
            async let v = VenueRepository.shared.fetchVenues(published: false)
            (cities, categories, venues) = try await (c, cats, v)
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }

    func deleteVenue(_ venue: Venue) async {
        do {
            try await AdminRepository.shared.deleteVenue(id: venue.id)
            venues.removeAll { $0.id == venue.id }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct AdminDashboardView: View {
    @State private var viewModel = AdminDashboardViewModel()
    @State private var showAddCity = false
    @State private var showAddCategory = false
    @State private var showAddVenue = false

    var body: some View {
        List {
            citiesSection
            categoriesSection
            venuesSection
        }
        .navigationTitle("Admin Panel")
        .navigationBarTitleDisplayMode(.large)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .overlay { if viewModel.isLoading { ProgressView() } }
        .sheet(isPresented: $showAddCity) {
            CityFormView { city in
                viewModel.cities.append(city)
            }
        }
        .sheet(isPresented: $showAddCategory) {
            CategoryFormView { cat in
                viewModel.categories.append(cat)
            }
        }
        .sheet(isPresented: $showAddVenue) {
            VenueFormView(
                cities: viewModel.cities,
                categories: viewModel.categories
            ) { venue in
                viewModel.venues.insert(venue, at: 0)
            }
        }
    }

    // MARK: - Sections

    private var citiesSection: some View {
        Section {
            ForEach(viewModel.cities) { city in
                HStack {
                    Image(systemName: "building.2")
                        .foregroundStyle(.blue)
                    Text(city.name)
                    Spacer()
                    Text(city.sortOrder.description)
                        .foregroundStyle(.tertiary)
                        .font(.caption)
                }
            }
            Button {
                showAddCity = true
            } label: {
                Label("Add city", systemImage: "plus.circle")
            }
        } header: {
            Text("Cities (\(viewModel.cities.count))")
        }
    }

    private var categoriesSection: some View {
        Section {
            ForEach(viewModel.categories) { cat in
                Label(cat.name, systemImage: cat.icon ?? "tag")
            }
            Button {
                showAddCategory = true
            } label: {
                Label("Add category", systemImage: "plus.circle")
            }
        } header: {
            Text("Categories (\(viewModel.categories.count))")
        }
    }

    private var venuesSection: some View {
        Section {
            ForEach(viewModel.venues) { venue in
                NavigationLink(destination: AdminVenueDetailView(venue: venue, categories: viewModel.categories)) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(venue.name).font(.headline)
                            if !venue.isPublished {
                                Text("DRAFT")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.15))
                                    .foregroundStyle(.orange)
                                    .clipShape(Capsule())
                            }
                        }
                        if let address = venue.address {
                            Text(address).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .onDelete { indexSet in
                Task {
                    for i in indexSet {
                        await viewModel.deleteVenue(viewModel.venues[i])
                    }
                }
            }

            Button {
                showAddVenue = true
            } label: {
                Label("Add venue", systemImage: "plus.circle")
            }
            .disabled(viewModel.cities.isEmpty)
        } header: {
            Text("Venues (\(viewModel.venues.count))")
        } footer: {
            if viewModel.cities.isEmpty {
                Text("Add a city first before creating venues.")
            }
        }
    }
}

// MARK: - Venue detail (admin)

struct AdminVenueDetailView: View {
    let venue: Venue
    let categories: [Category]

    @State private var dishes: [Dish] = []
    @State private var venueMedia: [Media] = []
    @State private var menuMedia: [Media] = []
    @State private var dishMedia: [UUID: [Media]] = [:]
    @State private var isPublished: Bool
    @State private var isLoading = false
    @State private var isUploading = false
    @State private var showAddDish = false
    @State private var galleryPickerItem: PhotosPickerItem?
    @State private var menuPickerItem: PhotosPickerItem?
    @State private var error: String?
    @State private var photoViewerIndex: Int?
    @State private var menuViewerURL: URL?

    init(venue: Venue, categories: [Category]) {
        self.venue = venue
        self.categories = categories
        _isPublished = State(initialValue: venue.isPublished)
    }

    private var calculatedRating: Double? {
        let ratings = dishes.compactMap { $0.authorRating }
        guard !ratings.isEmpty else { return nil }
        return Double(ratings.reduce(0, +)) / Double(ratings.count)
    }

    var body: some View {
        List {
            infoSection
            venuePhotosSection
            menuPhotoSection
            dishesSection

            if let e = error {
                Section { Text(e).foregroundStyle(.red).font(.footnote) }
            }
        }
        .navigationTitle(venue.name)
        .navigationBarTitleDisplayMode(.large)
        .task { await load() }
        .overlay { if isUploading { uploadingOverlay } }
        .sheet(isPresented: $showAddDish) {
            DishFormView(venueId: venue.id) { dish in
                dishes.append(dish)
            }
        }
        .onChange(of: galleryPickerItem) {
            guard let item = galleryPickerItem else { return }
            galleryPickerItem = nil
            Task { await uploadVenuePhoto(item: item) }
        }
        .onChange(of: menuPickerItem) {
            guard let item = menuPickerItem else { return }
            menuPickerItem = nil
            Task { await uploadMenuPhoto(item: item) }
        }
        .fullScreenCover(item: Binding(
            get: { photoViewerIndex.map { ViewerState(index: $0) } },
            set: { photoViewerIndex = $0?.index }
        )) { state in
            PhotoViewerHost(
                urls: venueMedia.compactMap(\.originalURL),
                initialIndex: state.index
            )
        }
        .fullScreenCover(item: Binding(
            get: { menuViewerURL.map { IdentifiableURL(url: $0) } },
            set: { menuViewerURL = $0?.url }
        )) { wrapper in
            PhotoViewerHost(urls: [wrapper.url], initialIndex: 0)
        }
    }

    private struct ViewerState: Identifiable {
        let index: Int
        var id: Int { index }
    }

    private struct IdentifiableURL: Identifiable {
        let url: URL
        var id: String { url.absoluteString }
    }

    // MARK: - Sections

    private var infoSection: some View {
        Section("Info") {
            if let address = venue.address { LabeledContent("Address", value: address) }
            LabeledContent("Lat/Lon", value: String(format: "%.5f, %.5f", venue.latitude, venue.longitude))
            if let r = calculatedRating {
                LabeledContent("Avg dish rating", value: String(format: "%.1f / 5", r))
            }
            if let display = venue.ratingDisplay {
                LabeledContent("Computed rating", value: display)
            }

            // Publish toggle
            Toggle("Published", isOn: $isPublished)
                .onChange(of: isPublished) { Task { await togglePublished() } }
        }
    }

    private var venuePhotosSection: some View {
        Section {
            if !venueMedia.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(venueMedia.enumerated()), id: \.element.id) { index, media in
                            photoThumbnail(media: media, onTap: {
                                photoViewerIndex = index
                            }, onDelete: {
                                Task { await deleteVenueMedia(media) }
                            })
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            PhotosPicker(selection: $galleryPickerItem, matching: .images) {
                Label("Add photo", systemImage: "plus.circle")
            }
        } header: {
            Text("Photos")
        } footer: {
            if !venueMedia.isEmpty {
                Text("Tap a photo to view full size")
                    .font(.caption2)
            }
        }
    }

    private var menuPhotoSection: some View {
        Section("Menu") {
            if !menuMedia.isEmpty {
                ForEach(menuMedia) { media in
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            if let url = media.originalURL {
                                menuViewerURL = url
                            }
                        } label: {
                            AsyncImage(url: media.thumbURL) { img in
                                img.resizable().scaledToFit()
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            } placeholder: {
                                Color.gray.opacity(0.15).frame(height: 200)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .buttonStyle(.plain)
                        Button(role: .destructive) {
                            Task { await deleteMenuMedia(media) }
                        } label: {
                            Label("Delete menu photo", systemImage: "trash")
                                .font(.caption)
                        }
                    }
                }
            }
            PhotosPicker(selection: $menuPickerItem, matching: .images) {
                Label(menuMedia.isEmpty ? "Add menu photo" : "Replace menu photo", systemImage: menuMedia.isEmpty ? "plus.circle" : "arrow.triangle.2.circlepath")
            }
        }
    }

    private var dishesSection: some View {
        Section {
            if isLoading {
                ProgressView()
            } else {
                ForEach(dishes) { dish in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(dish.name).font(.headline)
                            Spacer()
                            if let label = dish.ratingLabel {
                                Label(label, systemImage: "star.fill")
                                    .font(.caption).foregroundStyle(.yellow)
                            }
                        }
                        if let desc = dish.description {
                            Text(desc).font(.caption).foregroundStyle(.secondary)
                        }
                        if let photos = dishMedia[dish.id], !photos.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(photos) { media in
                                        AsyncImage(url: media.tinyThumbURL) { img in
                                            img.resizable().scaledToFill()
                                        } placeholder: {
                                            Color.gray.opacity(0.15)
                                        }
                                        .frame(width: 56, height: 56)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onDelete { indexSet in
                    Task {
                        for i in indexSet {
                            try? await AdminRepository.shared.deleteDish(id: dishes[i].id)
                            dishes.remove(at: i)
                            try? await AdminRepository.shared.recalculateVenueRating(venueId: venue.id)
                        }
                    }
                }
                Button { showAddDish = true } label: {
                    Label("Add dish", systemImage: "plus.circle")
                }
            }
        } header: {
            Text("Dishes (\(dishes.count))")
        }
    }

    private var uploadingOverlay: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            ProgressView("Uploading…")
                .padding(24)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Helpers

    private func photoThumbnail(media: Media, onTap: @escaping () -> Void, onDelete: @escaping () -> Void) -> some View {
        ZStack(alignment: .topTrailing) {
            Button(action: onTap) {
                AsyncImage(url: media.thumbURL) { img in
                    img.resizable().scaledToFit()
                } placeholder: {
                    Color.gray.opacity(0.15)
                }
                .frame(width: 130, height: 130)
                .background(Color.gray.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

            Button(action: onDelete) {
                Image(systemName: "xmark.circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color.black.opacity(0.6))
                    .font(.title3)
            }
            .offset(x: 6, y: -6)
        }
    }

    // MARK: - Actions

    private func togglePublished() async {
        do {
            try await AdminRepository.shared.updateVenue(
                id: venue.id,
                name: venue.name,
                description: venue.description,
                address: venue.address,
                latitude: venue.latitude,
                longitude: venue.longitude,
                authorRating: venue.authorRating,
                cleanlinessRating: venue.cleanlinessRating,
                isPublished: isPublished
            )
        } catch {
            self.error = error.localizedDescription
            isPublished.toggle() // revert on failure
        }
    }

    private func uploadVenuePhoto(item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let img = UIImage(data: data) else { return }
        isUploading = true
        do {
            let media = try await ImageService.shared.upload(
                image: img, entityType: "venue", entityId: venue.id,
                sortOrder: venueMedia.count
            )
            venueMedia.append(media)
        } catch {
            self.error = error.localizedDescription
        }
        isUploading = false
    }

    private func uploadMenuPhoto(item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let img = UIImage(data: data) else { return }
        isUploading = true
        do {
            // Replace existing menu photo if present
            for old in menuMedia { try? await ImageService.shared.delete(media: old) }
            menuMedia.removeAll()
            let media = try await ImageService.shared.upload(
                image: img, entityType: "menu", entityId: venue.id, sortOrder: 0
            )
            menuMedia.append(media)
        } catch {
            self.error = error.localizedDescription
        }
        isUploading = false
    }

    private func deleteVenueMedia(_ media: Media) async {
        do {
            try await ImageService.shared.delete(media: media)
            venueMedia.removeAll { $0.id == media.id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func deleteMenuMedia(_ media: Media) async {
        do {
            try await ImageService.shared.delete(media: media)
            menuMedia.removeAll { $0.id == media.id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Load

    private func load() async {
        isLoading = true
        do {
            async let d = VenueRepository.shared.fetchDishes(venueId: venue.id)
            async let vm = VenueRepository.shared.fetchMedia(entityType: "venue", entityId: venue.id)
            async let mm = VenueRepository.shared.fetchMedia(entityType: "menu", entityId: venue.id)
            (dishes, venueMedia, menuMedia) = try await (d, vm, mm)

            var dm: [UUID: [Media]] = [:]
            for dish in dishes {
                dm[dish.id] = try await VenueRepository.shared.fetchMedia(entityType: "dish", entityId: dish.id)
            }
            dishMedia = dm
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }
}
