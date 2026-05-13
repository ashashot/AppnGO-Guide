import Foundation

struct Venue: Codable, Identifiable {
    let id: UUID
    let cityId: UUID
    let name: String
    let description: String?
    let address: String?
    let latitude: Double
    let longitude: Double
    let authorRating: Double?
    let isPublished: Bool
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case cityId = "city_id"
        case name, description, address, latitude, longitude
        case authorRating = "author_rating"
        case isPublished = "is_published"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var ratingInt: Int? {
        authorRating.map { Int($0) }
    }
}
