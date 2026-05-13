import Foundation

struct Media: Codable, Identifiable {
    let id: UUID
    let entityType: String
    let entityId: UUID
    let storagePath: String
    let sortOrder: Int
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case id
        case entityType = "entity_type"
        case entityId = "entity_id"
        case storagePath = "storage_path"
        case sortOrder = "sort_order"
        case createdAt = "created_at"
    }

    // Supabase Image Transformations endpoint
    var thumbURL: URL? {
        URL(string: "https://ddgjptloolrnxbaichjh.supabase.co/storage/v1/render/image/public/\(storagePath)?width=600&height=600&quality=95")
    }

    var tinyThumbURL: URL? {
        URL(string: "https://ddgjptloolrnxbaichjh.supabase.co/storage/v1/render/image/public/\(storagePath)?width=120&height=120&quality=85")
    }

    var originalURL: URL? {
        URL(string: "https://ddgjptloolrnxbaichjh.supabase.co/storage/v1/object/public/\(storagePath)")
    }
}
