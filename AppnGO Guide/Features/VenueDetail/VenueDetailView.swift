import SwiftUI
import MapKit
import UIKit
import Kingfisher

struct VenueDetailView: View {
    let venue: Venue
     @State private var viewModel: VenueDetailViewModel
     @State private var venuePhotoIndex: Int?
     @State private var dishPhotoState: DishPhotoState?

    init(venue: Venue) {
        self.venue = venue
         _viewModel = State(initialValue: VenueDetailViewModel(venue: venue))
     }

    private struct VenuePhotoState: Identifiable {
        let index: Int
        var id: Int { index }
     }

    private struct DishPhotoState: Identifiable {
        let id = UUID()
        let urls: [URL]
        let initialIndex: Int
     }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                photoCarousel

                VStack(alignment: .leading, spacing: 16) {
                    headerSection
                    if let desc = venue.description, !desc.isEmpty {
                        Text(desc)
                             .font(.body)
                     }
                    if !viewModel.dishes.isEmpty {
                        Divider()
                        dishesSection
                     }
                    Divider()
                    mapSection
                    if let displayName = viewModel.authorDisplayName, !displayName.isEmpty {
                        Text("Reviewed by \(displayName)")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 4)
                    }
                 }
                 .padding()
             }
         }
         .navigationTitle(venue.name)
         .navigationBarTitleDisplayMode(.inline)
         .task { await viewModel.load() }
         .fullScreenCover(item: Binding(
            get: { venuePhotoIndex.map { VenuePhotoState(index: $0) } },
            set: { venuePhotoIndex = $0?.index }
         )) { state in
            PhotoViewerHost(
                urls: viewModel.photos.compactMap(\.originalURL),
                initialIndex: state.index
             )
         }
         .fullScreenCover(item: $dishPhotoState) { state in
            PhotoViewerHost(urls: state.urls, initialIndex: state.initialIndex)
         }
     }

     @ViewBuilder
    private var photoCarousel: some View {
        if viewModel.photos.isEmpty {
            Rectangle()
                 .fill(.gray.opacity(0.12))
                 .frame(height: 240)
                 .overlay {
                    Image(systemName: "photo")
                         .font(.largeTitle)
                         .foregroundStyle(.gray.opacity(0.4))
                 }
         } else {
            TabView {
                ForEach(Array(viewModel.photos.enumerated()), id: \.element.id) { index, photo in
                    Button {
                        venuePhotoIndex = index
                     } label: {
                        KFImage.url(photo.thumbURL)
                              .placeholder {
                                 Rectangle().fill(.gray.opacity(0.12))
                              }
                              .resizable()
                              .scaledToFit()
                              .frame(maxWidth: .infinity, maxHeight: .infinity)
                     }
                     .buttonStyle(.plain)
                 }
             }
             .tabViewStyle(.page(indexDisplayMode: .automatic))
             .frame(height: 300)
             .background(Color.gray.opacity(0.05))
         }
     }

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(venue.name)
                     .font(.title2.bold())
                if let address = venue.address {
                    Text(address)
                         .font(.subheadline)
                         .foregroundStyle(.secondary)
                 }
              }
            Spacer()
            if let display = venue.ratingDisplay {
                RatingBadge(display: display)
             }
         }
     }

    private var dishesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Must try")
                 .font(.headline)
            ForEach(viewModel.dishes) { dish in
                DishRowView(
                    dish: dish,
                    media: viewModel.dishMedia[dish.id] ?? []
                 ) { index in
                    let urls = (viewModel.dishMedia[dish.id] ?? []).compactMap(\.originalURL)
                    guard !urls.isEmpty else { return }
                    dishPhotoState = DishPhotoState(urls: urls, initialIndex: index)
                 }
                if dish.id != viewModel.dishes.last?.id {
                    Divider()
                 }
             }
         }
     }

    private var mapSection: some View {
        let coordinate = CLLocationCoordinate2D(latitude: venue.latitude, longitude: venue.longitude)
        let region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.003, longitudeDelta: 0.003)
         )

        return VStack(alignment: .leading, spacing: 8) {
            Text("On the map")
                 .font(.headline)
            ZStack(alignment: .topTrailing) {
                Map(position: .constant(.region(region))) {
                    Marker(venue.name, coordinate: coordinate)
                 }
                 .frame(height: 160)
                 .clipShape(RoundedRectangle(cornerRadius: 12))
                 .allowsHitTesting(false)

                Button {
                    let lat = venue.latitude
                    let lon = venue.longitude
                    let name = venue.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    if let url = URL(string: "maps://?ll=\(lat),\(lon)&q=\(name)") {
                        UIApplication.shared.open(url)
                     }
                 } label: {
                    Label("Open", systemImage: "arrow.up.right.square")
                         .font(.caption.bold())
                         .padding(.horizontal, 8)
                         .padding(.vertical, 5)
                         .background(.regularMaterial, in: Capsule())
                 }
                 .padding(8)
             }
         }
     }
}

struct RatingBadge: View {
    let display: String

    var body: some View {
        Text(display)
             .font(.title2.bold())
             .foregroundStyle(.white)
             .frame(width: 56, height: 48)
             .background(.blue, in: RoundedRectangle(cornerRadius: 12))
     }
}

struct DishRowView: View {
    let dish: Dish
    let media: [Media]
    let onPhotoTap: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(dish.name)
                         .font(.subheadline.weight(.medium))
                    if let desc = dish.description {
                        Text(desc)
                             .font(.caption)
                             .foregroundStyle(.secondary)
                     }
                 }
                Spacer()
                if let label = dish.ratingLabel {
                    Text(label)
                         .font(.caption.bold())
                         .foregroundStyle(.blue)
                 }
             }

            if !media.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(media.enumerated()), id: \.element.id) { index, photo in
                            Button {
                                onPhotoTap(index)
                             } label: {
                                KFImage.url(photo.tinyThumbURL)
                                       .placeholder {
                                         Color.gray.opacity(0.15)
                                       }
                                       .resizable()
                                       .scaledToFill()
                                       .frame(width: 72, height: 72)
                                       .clipShape(RoundedRectangle(cornerRadius: 8))
                             }
                             .buttonStyle(.plain)
                         }
                     }
                 }
             }
         }
         .padding(.vertical, 4)
     }
}
