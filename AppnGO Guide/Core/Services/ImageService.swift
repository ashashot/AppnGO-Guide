import UIKit
import Supabase

final class ImageService {
    static let shared = ImageService()

    func upload(
        image: UIImage,
        entityType: String,
        entityId: UUID,
        sortOrder: Int
    ) async throws -> Media {
        let data = compress(image)
        let path = "\(entityType)/\(entityId.uuidString)/\(UUID().uuidString).jpg"

        try await supabase.storage
            .from("media")
            .upload(path, data: data, options: FileOptions(contentType: "image/jpeg", upsert: false))

        struct Payload: Encodable {
            let entity_type: String
            let entity_id: String
            let storage_path: String
            let sort_order: Int
        }
        return try await supabase.from("media")
            .insert(Payload(
                entity_type: entityType,
                entity_id: entityId.uuidString,
                storage_path: "media/\(path)",
                sort_order: sortOrder
            ))
            .select()
            .single()
            .execute()
            .value
    }

    func delete(media: Media) async throws {
        let path = media.storagePath.hasPrefix("media/")
            ? String(media.storagePath.dropFirst("media/".count))
            : media.storagePath
        try await supabase.storage.from("media").remove(paths: [path])
        try await supabase.from("media")
            .delete()
            .eq("id", value: media.id.uuidString)
            .execute()
    }

    // MARK: - Private

    private func compress(_ image: UIImage) -> Data {
        let maxDim: CGFloat = 1200
        let scale = min(maxDim / image.size.width, maxDim / image.size.height, 1)
        let newSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: 0.85) ?? Data()
    }
}
