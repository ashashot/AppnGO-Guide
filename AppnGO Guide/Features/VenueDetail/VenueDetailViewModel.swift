import Foundation
import Observation
import Supabase

@Observable
final class VenueDetailViewModel {
    var dishes: [Dish] = []
    var photos: [Media] = []
    var dishMedia: [UUID: [Media]] = [:]
    var authorDisplayName: String?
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
            let (loadedDishes, loadedPhotos) = try await (dishesTask, photosTask)
            dishes = loadedDishes
            photos = loadedPhotos

            authorDisplayName = try? await repository.fetchAuthorName(venueId: venue.id)

            dishMedia = try await repository.fetchMediaGrouped(
                entityType: "dish",
                entityIds: loadedDishes.map(\Dish.id)
            )
        } catch {
            print("VenueDetailViewModel error:", error)
        }
        isLoading = false
    }
}
