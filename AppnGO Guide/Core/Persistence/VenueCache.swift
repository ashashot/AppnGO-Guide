import Foundation
import SwiftData

@Model
final class VenueCache {
     @Attribute(.unique) var id: UUID = UUID()
    var cityId: UUID = UUID()
    var name: String = ""
    var venueDescription: String?
    var address: String?
    var latitude: Double = 0
    var longitude: Double = 0
    var authorRating: Int?
    var cleanlinessRating: Int?
    var computedRating: Double?
    var isPublished: Bool = false
    var createdAt: Date = Date.distantPast
    var updatedAt: Date = Date.distantPast
    var coverStoragePath: String?
    var cachedAt: Date = Date.distantPast
    var userId: UUID?
    var authorDisplayName: String?

    init(from venue: Venue, coverStoragePath: String? = nil) {
        self.id = venue.id
        self.cityId = venue.cityId
        self.name = venue.name
        self.venueDescription = venue.description
        self.address = venue.address
        self.latitude = venue.latitude
        self.longitude = venue.longitude
        self.authorRating = venue.authorRating
        self.cleanlinessRating = venue.cleanlinessRating
        self.computedRating = venue.computedRating
        self.isPublished = venue.isPublished
        self.userId = venue.userId
        self.authorDisplayName = venue.authorDisplayName
        self.createdAt = venue.createdAt
        self.updatedAt = venue.updatedAt
        self.coverStoragePath = coverStoragePath
        self.cachedAt = Date()
    }

    func toVenue() -> Venue {
        Venue(
            id: id,
            cityId: cityId,
            name: name,
            description: venueDescription,
            address: address,
            latitude: latitude,
            longitude: longitude,
            authorRating: authorRating,
            cleanlinessRating: cleanlinessRating,
            computedRating: computedRating,
            isPublished: isPublished,
            userId: userId,
            authorDisplayName: authorDisplayName,
            createdAt: createdAt,
            updatedAt: updatedAt
         )
    }
}
