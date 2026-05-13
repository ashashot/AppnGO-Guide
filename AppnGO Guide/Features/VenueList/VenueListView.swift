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
                            VenueRowView(venue: venue, coverURL: viewModel.coverURLs[venue.id])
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
    let coverURL: URL?

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let url = coverURL {
                    
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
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
