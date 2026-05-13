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
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }

    // Отображаемый рейтинг: "4.3", "5.0" и т.д.
    var ratingDisplay: String? {
        computedRating.map { String(format: "%.1f", $0) }
    }

    // Для обратной совместимости с компонентами, ожидающими Int
    var ratingInt: Int? {
        computedRating.map { Int($0.rounded()) }
    }
}
