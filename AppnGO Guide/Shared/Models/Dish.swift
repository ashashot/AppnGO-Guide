import Foundation

struct Dish: Codable, Identifiable {
    let id: UUID
    let venueId: UUID
    let name: String
    let description: String?
    let authorRating: Int?
    let createdAt: Date
    let updatedAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case venueId = "venue_id"
        case name, description
        case authorRating = "author_rating"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    var ratingLabel: String? {
        authorRating.flatMap { DishRating(rawValue: $0)?.label }
    }

    var ratingInt: Int? { authorRating }
}
