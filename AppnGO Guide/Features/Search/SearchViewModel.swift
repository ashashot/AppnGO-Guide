import Foundation
import Observation

@Observable
final class SearchViewModel {
    var searchText: String = ""
    private(set) var allVenues: [Venue] = []
    private(set) var coverURLs: [UUID: URL] = [:]
    private(set) var isLoading = false

    var results: [Venue] {
        let trimmed = searchText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return [] }
        return allVenues.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }

    private let repository = VenueRepository.shared

    func load(showAll: Bool = false) async {
        guard allVenues.isEmpty else { return }
        isLoading = true
        do {
            allVenues = try await repository.fetchVenues(published: !showAll)
            let covers = try await repository.fetchCoverMedia(venueIds: allVenues.map(\.id))
            coverURLs = covers.compactMapValues { $0.tinyThumbURL }
        } catch {
            print("SearchViewModel error:", error)
        }
        isLoading = false
    }
}
