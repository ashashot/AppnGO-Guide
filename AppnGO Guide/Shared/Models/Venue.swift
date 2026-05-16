import Foundation

struct Venue: Codable, Identifiable {
    let id: UUID
    let cityId: UUID
    let name: String
    let description: String?
    let address: String?
    let latitude: Double
    let longitude: Double
    let authorRating: Int?
    let cleanlinessRating: Int?
    let computedRating: Double?
    let isPublished: Bool
    let userId: UUID?
    let authorDisplayName: String?
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case cityId = "city_id"
        case name, description, address, latitude, longitude
        case authorRating = "author_rating"
        case cleanlinessRating = "cleanliness_rating"
        case computedRating = "computed_rating"
        case isPublished = "is_published"
        case userId = "user_id"
        case authorDisplayName = "author_display_name"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    // Display rating: "4.3", "5.0", etc.
    var ratingDisplay: String? {
        computedRating.map { String(format: "%.1f", $0) }
    }

    // For backward compatibility with components expecting Int
    var ratingInt: Int? {
        computedRating.map { Int($0.rounded()) }
    }
}
