import SwiftUI

struct VenueDetailView: View {
    let venue: Venue
    @State private var viewModel: VenueDetailViewModel
    @State private var photoViewerIndex: Int?

    init(venue: Venue) {
        self.venue = venue
        _viewModel = State(initialValue: VenueDetailViewModel(venue: venue))
    }

    private struct ViewerState: Identifiable {
        let index: Int
        var id: Int { index }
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
                }
                .padding()
            }
        }
        .navigationTitle(venue.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .fullScreenCover(item: Binding(
            get: { photoViewerIndex.map { ViewerState(index: $0) } },
            set: { photoViewerIndex = $0?.index }
        )) { state in
            PhotoViewerHost(
                urls: viewModel.photos.compactMap(\.originalURL),
                initialIndex: state.index
            )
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
                        photoViewerIndex = index
                    } label: {
                        AsyncImage(url: photo.thumbURL) { image in
                            image
                                .resizable()
                                .scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } placeholder: {
                            Rectangle().fill(.gray.opacity(0.12))
                        }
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
                DishRowView(dish: dish)
                if dish.id != viewModel.dishes.last?.id {
                    Divider().padding(.leading, 0)
                }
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

    var body: some View {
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
        .padding(.vertical, 4)
    }
}
