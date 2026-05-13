import Foundation
import Observation
import Supabase

@Observable
final class VenueDetailViewModel {
    var dishes: [Dish] = []
    var photos: [Media] = []
    var isLoading = false

    private let venue: Venue
    private let repository = VenueRepository.shared

    init(venue: Venue) {
        self.venue = venue
    }

    func load() async {
        isLoading = true
        do {
            async let dishesTask = repository.fetchDishes(venueId: venue.id)
            async let photosTask = repository.fetchMedia(entityType: "venue", entityId: venue.id)
            (dishes, photos) = try await (dishesTask, photosTask)
        } catch {
            print("VenueDetailViewModel error:", error)
        }
        isLoading = false
    }
}
