import SwiftUI

struct VenueListView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var viewModel = VenueListViewModel()

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = viewModel.error {
                    ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
                } else if viewModel.venues.isEmpty {
                    ContentUnavailableView("No places yet", systemImage: "fork.knife")
                } else {
                    List(viewModel.venues) { venue in
                        NavigationLink(destination: VenueDetailView(venue: venue)) {
                            VenueRowView(venue: venue)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Places")
            .task { await viewModel.load(showAll: adminSession.isAdmin) }
            .refreshable { await viewModel.load(showAll: adminSession.isAdmin) }
        }
    }
}

private struct VenueRowView: View {
    let venue: Venue

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(venue.name)
                .font(.headline)
            if let address = venue.address {
                Text(address)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let rating = venue.ratingInt {
                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                    Text("\(rating)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
