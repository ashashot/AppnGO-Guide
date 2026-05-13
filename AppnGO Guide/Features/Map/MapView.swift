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
                    VenueMapPin(rating: venue.ratingInt)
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

    var body: some View {
        ZStack {
            Circle()
                .fill(.blue)
                .frame(width: 38, height: 38)
                .shadow(radius: 3)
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
