import Foundation
import Observation
import Supabase

@Observable
final class MapViewModel {
    var venues: [Venue] = []
    var coverURLs: [UUID: URL] = [:]
    var isLoading = false

    private let repository = VenueRepository.shared

    func load(showAll: Bool = false) async {
        isLoading = true
        do {
            venues = try await repository.fetchVenues(published: !showAll)
            let covers = try await repository.fetchCoverMedia(venueIds: venues.map(\.id))
            coverURLs = covers.compactMapValues { $0.tinyThumbURL }
        } catch {
            print("MapViewModel error:", error)
        }
        isLoading = false
    }
}
