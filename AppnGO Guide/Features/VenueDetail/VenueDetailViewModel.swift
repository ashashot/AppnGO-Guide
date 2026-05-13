import Foundation
import Observation
import Supabase

@Observable
final class VenueDetailViewModel {
    var dishes: [Dish] = []
    var photos: [Media] = []
    var dishMedia: [UUID: [Media]] = [:]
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

            await withTaskGroup(of: (UUID, [Media]).self) { group in
                for dish in loadedDishes {
                    group.addTask {
                        let media = (try? await self.repository.fetchMedia(entityType: "dish", entityId: dish.id)) ?? []
                        return (dish.id, media)
                    }
                }
                var map: [UUID: [Media]] = [:]
                for await (id, media) in group where !media.isEmpty {
                    map[id] = media
                }
                dishMedia = map
            }
        } catch {
            print("VenueDetailViewModel error:", error)
        }
        isLoading = false
    }
}
