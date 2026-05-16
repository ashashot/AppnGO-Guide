import SwiftUI
import Kingfisher

struct SearchView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var store = VenueStore.shared
    @State private var searchText: String = ""

    private var results: [Venue] {
        let trimmed = searchText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return store.venues.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    ContentUnavailableView(
                        "Find a place",
                        systemImage: "magnifyingglass",
                        description: Text("Type a name to search")
                    )
                } else if results.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    List {
                        Section {
                            ForEach(results) { venue in
                                NavigationLink(destination: VenueDetailView(venue: venue)) {
                                    SearchResultRowView(
                                        venue: venue,
                                        coverURL: store.coverURLs[venue.id]
                                    )
                                }
                            }
                        } header: {
                            Text("\(results.count) places found")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .textCase(nil)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search places")
            .task(id: adminSession.isAdmin) { await store.refresh(showAll: adminSession.isAdmin) }
        }
    }
}

private struct SearchResultRowView: View {
    let venue: Venue
    let coverURL: URL?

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
                        Image(systemName: "fork.knife").foregroundStyle(.blue)
                    }
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(venue.name).font(.headline)
                if let address = venue.address {
                    Text(address)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let display = venue.ratingDisplay {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill").foregroundStyle(.yellow)
                        Text(display)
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
