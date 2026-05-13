import SwiftUI
import MapKit

struct MapView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var viewModel = MapViewModel()
    @State private var selectedVenue: Venue?
    @State private var position: MapCameraPosition = .automatic

    var body: some View {
        Map(position: $position) {
            ForEach(viewModel.venues) { venue in
                Annotation(venue.name, coordinate: venue.coordinate) {
                    VenueMapPin(rating: venue.ratingInt, coverURL: viewModel.coverURLs[venue.id])
                        .onTapGesture { selectedVenue = venue }
                }
            }
        }
        .ignoresSafeArea(edges: .top)
        .sheet(item: $selectedVenue) { venue in
            NavigationStack {
                VenueDetailView(venue: venue)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { selectedVenue = nil }
                        }
                    }
            }
            .presentationDetents([.medium, .large])
        }
        .task { await viewModel.load(showAll: adminSession.isAdmin) }
    }
}

private struct VenueMapPin: View {
    let rating: Int?
    let coverURL: URL?

    var body: some View {
        ZStack {
            Circle()
                .fill(.white)
                .frame(width: 46, height: 46)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)

            if let url = coverURL {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(width: 42, height: 42)
                        .clipShape(Circle())
                } placeholder: {
                    pinContent
                }
            } else {
                pinContent
            }
        }
    }

    @ViewBuilder
    private var pinContent: some View {
        Circle()
            .fill(.blue)
            .frame(width: 42, height: 42)
            .overlay {
                if let r = rating {
                    Text("\(r)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                } else {
                    Image(systemName: "fork.knife")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
            }
    }
}

extension Venue {
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
