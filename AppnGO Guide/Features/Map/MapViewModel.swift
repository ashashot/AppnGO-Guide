import Foundation
import Observation
import Supabase

@Observable
final class MapViewModel {
    var venues: [Venue] = []
    var isLoading = false

    private let repository = VenueRepository.shared

    func load(showAll: Bool = false) async {
        isLoading = true
        do {
            venues = try await repository.fetchVenues(published: !showAll)
        } catch {
            print("MapViewModel error:", error)
        }
        isLoading = false
    }
}
