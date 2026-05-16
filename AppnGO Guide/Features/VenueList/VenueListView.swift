import SwiftUI
import Kingfisher

struct VenueListView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var store = VenueStore.shared
    @State private var selectedCityId: UUID?

    private var displayedVenues: [Venue] {
        guard let cityId = selectedCityId else { return store.venues }
        return store.venues.filter { $0.cityId == cityId }
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.isLoading && store.venues.isEmpty {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = store.lastError, store.venues.isEmpty {
                    ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
                } else if displayedVenues.isEmpty {
                    ContentUnavailableView("No places yet", systemImage: "fork.knife")
                } else {
                    List(displayedVenues) { venue in
                        NavigationLink(destination: VenueDetailView(venue: venue)) {
                            VenueRowView(venue: venue, coverURL: store.coverURLs[venue.id])
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Places")
            .task(id: adminSession.isAdmin) { await store.refresh(showAll: adminSession.isAdmin) }
            .refreshable { await store.refresh(showAll: adminSession.isAdmin, force: true) }
        }
    }
}

private struct VenueRowView: View {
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
                        Image(systemName: "fork.knife")
                            .foregroundStyle(.blue)
                    }
                }
            }
            .frame(width: 60, height: 60)
            .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(venue.name)
                    .font(.headline)
                if let address = venue.address {
                    Text(address)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let display = venue.ratingDisplay {
                    HStack(spacing: 3) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(.yellow)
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
    VenueListView()
        .environment(AdminSession())
}
