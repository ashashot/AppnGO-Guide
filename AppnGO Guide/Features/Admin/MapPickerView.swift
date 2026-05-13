import SwiftUI
import MapKit
import CoreLocation

struct MapPickerView: View {
    @Binding var coordinate: CLLocationCoordinate2D?
    @Binding var address: String
    @Environment(\.dismiss) private var dismiss

    @State private var position: MapCameraPosition = .userLocation(
        fallback: .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 34.1425, longitude: -118.2551),
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        ))
    )
    @State private var isGeocoding = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                MapReader { proxy in
                    Map(position: $position) {
                        if let coord = coordinate {
                            Marker("", coordinate: coord)
                                .tint(.red)
                        }
                    }
                    .onTapGesture { screenPoint in
                        guard let coord = proxy.convert(screenPoint, from: .local) else { return }
                        coordinate = coord
                        Task { await reverseGeocode(coord) }
                    }
                }

                addressBanner
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle("Set Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .disabled(coordinate == nil)
                }
            }
        }
    }

    private var addressBanner: some View {
        VStack(spacing: 4) {
            if isGeocoding {
                ProgressView()
                    .tint(.secondary)
            } else if let coord = coordinate {
                Label(
                    address.isEmpty ? String(format: "%.5f, %.5f", coord.latitude, coord.longitude) : address,
                    systemImage: "mappin.circle.fill"
                )
                .font(.footnote)
                .lineLimit(2)
            } else {
                Label("Tap on the map to set location", systemImage: "hand.tap")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 16)
        .padding(.bottom, 32)
    }

    private func reverseGeocode(_ coord: CLLocationCoordinate2D) async {
        isGeocoding = true
        defer { isGeocoding = false }
        let location = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        var parts: [String] = []
        if #available(iOS 26.0, *) {
            if let request = MKReverseGeocodingRequest(location: location),
               let item = try? await request.mapItems.first {
                if let street = item.address?.shortAddress { parts.append(street) }
                if let city = item.addressRepresentations?.cityName { parts.append(city) }
            }
        } else {
            if let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first {
                if let number = placemark.subThoroughfare { parts.append(number) }
                if let street = placemark.thoroughfare { parts.append(street) }
                if let city = placemark.locality { parts.append(city) }
            }
        }
        address = parts.joined(separator: ", ")
    }
}
