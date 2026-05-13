import Foundation

struct City: Codable, Identifiable {
    let id: UUID
    let name: String
    let country: String?
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, name, country
        case sortOrder = "sort_order"
    }
}
