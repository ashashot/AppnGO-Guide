import SwiftUI
import MapKit
import Kingfisher

struct MapView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var store = VenueStore.shared
    @State private var locationService = LocationService()
    @State private var selectedVenue: Venue?
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var centeredOnUserOnce = false
    @Namespace private var mapScope

    var body: some View {
        Map(position: $position, scope: mapScope) {
            UserAnnotation()
            ForEach(store.venues) { venue in
                Annotation(venue.name, coordinate: venue.coordinate) {
                    VenueMapPin(rating: venue.ratingInt, coverURL: store.coverURLs[venue.id])
                        .onTapGesture { selectedVenue = venue }
                }
            }
        }
        .mapControls {
            MapScaleView()
        }
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .bottomTrailing) {
            VStack(spacing: 12) {
                MapCompass(scope: mapScope)
                MapUserLocationButton(scope: mapScope)
            }
            .padding(.trailing, 12)
            .padding(.bottom, 16)
        }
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
        .onChange(of: locationService.userLocation) { _, location in
            guard !centeredOnUserOnce, let coord = location?.coordinate else { return }
            centeredOnUserOnce = true
            withAnimation {
                position = .region(
                    MKCoordinateRegion(
                        center: coord,
                        latitudinalMeters: 2000,
                        longitudinalMeters: 2000
                    )
                )
            }
        }
        .task(id: adminSession.isAdmin) {
            locationService.requestPermissionAndStart()
            await store.refresh(showAll: adminSession.isAdmin)
        }
        .onDisappear { locationService.stop() }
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
                KFImage.url(url)
                    .placeholder {
                        pinContent
                    }
                    .resizable()
                    .scaledToFill()
                    .frame(width: 42, height: 42)
                    .clipShape(Circle())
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
