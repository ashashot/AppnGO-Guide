import SwiftUI
import Kingfisher

struct SearchView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var store = VenueStore.shared
    @State private var searchText: String = ""
    @State private var venueResults: [Venue] = []
    @State private var dishResults: [(dish: Dish, venue: Venue)] = []
    @State private var isSearching = false

    private var hasResults: Bool { !venueResults.isEmpty || !dishResults.isEmpty }

    var body: some View {
        NavigationStack {
            Group {
                if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    ContentUnavailableView(
                        "Find a place or dish",
                        systemImage: "magnifyingglass",
                        description: Text("Search by name, description or address")
                    )
                } else if isSearching && !hasResults {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if !hasResults {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    List {
                        if !venueResults.isEmpty {
                            Section {
                                ForEach(venueResults) { venue in
                                    NavigationLink(destination: VenueDetailView(venue: venue)) {
                                        SearchResultRowView(
                                            title: venue.name,
                                            subtitle: venue.address,
                                            ratingDisplay: venue.ratingDisplay,
                                            coverURL: store.coverURLs[venue.id]
                                        )
                                    }
                                }
                            } header: {
                                Text("Places (\(venueResults.count))")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .textCase(nil)
                            }
                        }
                        if !dishResults.isEmpty {
                            Section {
                                ForEach(dishResults, id: \.dish.id) { pair in
                                    NavigationLink(destination: VenueDetailView(venue: pair.venue)) {
                                        SearchResultRowView(
                                            title: pair.dish.name,
                                            subtitle: pair.venue.name,
                                            ratingDisplay: pair.dish.ratingLabel,
                                            coverURL: store.coverURLs[pair.venue.id],
                                            iconSystemName: "leaf"
                                        )
                                    }
                                }
                            } header: {
                                Text("Dishes (\(dishResults.count))")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .textCase(nil)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search places & dishes")
            .task(id: adminSession.isAdmin) {
                await store.refresh(showAll: adminSession.isAdmin)
            }
            .task(id: searchText) {
                await runSearch()
            }
        }
    }

    private func runSearch() async {
        let trimmed = searchText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            venueResults = []
            dishResults = []
            isSearching = false
            return
        }

        do {
            try await Task.sleep(for: .milliseconds(300))
        } catch {
            return
        }

        isSearching = true
        defer { isSearching = false }

        do {
            async let venuesTask = VenueRepository.shared.searchVenues(
                query: trimmed,
                published: !adminSession.isAdmin
            )
            async let dishesTask = VenueRepository.shared.searchDishes(query: trimmed)
            let (venues, dishes) = try await (venuesTask, dishesTask)
            try Task.checkCancellation()

            let venueById = Dictionary(uniqueKeysWithValues: store.venues.map { ($0.id, $0) })
            venueResults = venues
            dishResults = dishes.compactMap { dish in
                guard let venue = venueById[dish.venueId] else { return nil }
                return (dish, venue)
            }
        } catch is CancellationError {
            return
        } catch {
            // Offline / server error — fall back to in-memory store across name/description/address.
            venueResults = store.venues.filter { venue in
                venue.name.localizedCaseInsensitiveContains(trimmed) ||
                (venue.description?.localizedCaseInsensitiveContains(trimmed) ?? false) ||
                (venue.address?.localizedCaseInsensitiveContains(trimmed) ?? false)
            }
            dishResults = []
        }
    }
}

private struct SearchResultRowView: View {
    let title: String
    let subtitle: String?
    let ratingDisplay: String?
    let coverURL: URL?
    var iconSystemName: String = "fork.knife"

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let url = coverURL {
                    KFImage.url(url)
                        .placeholder {
                            Color.gray.opacity(0.12)
                        }
                } else {
                    ZStack {
                        Color.blue.opacity(0.1)
                        Image(systemName: iconSystemName).foregroundStyle(.blue)
                    }
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let ratingDisplay {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill").foregroundStyle(.yellow)
                        Text(ratingDisplay)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    SearchView()
        .environment(AdminSession())
}
