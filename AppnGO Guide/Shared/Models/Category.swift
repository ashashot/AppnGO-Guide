import Foundation

struct Category: Codable, Identifiable {
    let id: String          // text in DB, not UUID
    let name: String
    let icon: String?
    let sortOrder: Int

    enum CodingKeys: String, CodingKey {
        case id, name, icon
        case sortOrder = "sort_order"
    }
}
