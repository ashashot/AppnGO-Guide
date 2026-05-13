import Foundation
import Observation
import Supabase

@Observable
final class VenueListViewModel {
    var venues: [Venue] = []
    var isLoading = false
    var error: String?
    var selectedCityId: UUID?

    private let repository = VenueRepository.shared

    func load(showAll: Bool = false) async {
        isLoading = true
        error = nil
        do {
            venues = try await repository.fetchVenues(
                cityId: selectedCityId,
                published: !showAll
            )
        } catch {
            self.error = error.localizedDescription
            print("VenueListViewModel error:", error)
        }
        isLoading = false
    }
}
