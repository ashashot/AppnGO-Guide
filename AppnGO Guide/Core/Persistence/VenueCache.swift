import Foundation
import SwiftData

@Model
final class VenueCache {
    var id: UUID
    var cityId: UUID
    var name: String
    var venueDescription: String?
    var address: String?
    var latitude: Double
    var longitude: Double
    var authorRating: Double?
    var isPublished: Bool
    var updatedAt: Date

    init(from venue: Venue) {
        self.id = venue.id
        self.cityId = venue.cityId
        self.name = venue.name
        self.venueDescription = venue.description
        self.address = venue.address
        self.latitude = venue.latitude
        self.longitude = venue.longitude
        self.authorRating = venue.authorRating
        self.isPublished = venue.isPublished
        self.updatedAt = venue.updatedAt
    }
}
