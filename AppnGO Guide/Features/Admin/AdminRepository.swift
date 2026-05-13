import Foundation
import Supabase

final class AdminRepository {
    static let shared = AdminRepository()

    // MARK: - Cities

    func createCity(name: String, country: String, sortOrder: Int) async throws -> City {
        struct Payload: Encodable {
            let name: String
            let country: String
            let sort_order: Int
        }
        return try await supabase.from("cities")
            .insert(Payload(name: name, country: country, sort_order: sortOrder))
            .select()
            .single()
            .execute()
            .value
    }

    // MARK: - Categories

    func createCategory(id: String, name: String, icon: String?, sortOrder: Int) async throws -> Category {
        struct Payload: Encodable {
            let id: String
            let name: String
            let icon: String?
            let sort_order: Int
        }
        return try await supabase.from("categories")
            .insert(Payload(id: id, name: name, icon: icon, sort_order: sortOrder))
            .select()
            .single()
            .execute()
            .value
    }

    // MARK: - Venues

    func createVenue(
        cityId: UUID,
        name: String,
        description: String?,
        address: String?,
        latitude: Double,
        longitude: Double,
        authorRating: Double?,
        isPublished: Bool,
        categoryIds: [String]
    ) async throws -> Venue {
        struct Payload: Encodable {
            let city_id: String
            let name: String
            let description: String?
            let address: String?
            let latitude: Double
            let longitude: Double
            let author_rating: Double?
            let is_published: Bool
        }
        let venue: Venue = try await supabase.from("venues")
            .insert(Payload(
                city_id: cityId.uuidString,
                name: name,
                description: description?.nilIfEmpty,
                address: address?.nilIfEmpty,
                latitude: latitude,
                longitude: longitude,
                author_rating: authorRating,
                is_published: isPublished
            ))
            .select()
            .single()
            .execute()
            .value

        if !categoryIds.isEmpty {
            struct Link: Encodable {
                let venue_id: String
                let category_id: String
            }
            let links = categoryIds.map { Link(venue_id: venue.id.uuidString, category_id: $0) }
            try await supabase.from("venue_categories").insert(links).execute()
        }

        return venue
    }

    func updateVenue(
        id: UUID,
        name: String,
        description: String?,
        address: String?,
        latitude: Double,
        longitude: Double,
        authorRating: Double?,
        isPublished: Bool
    ) async throws {
        struct Payload: Encodable {
            let name: String
            let description: String?
            let address: String?
            let latitude: Double
            let longitude: Double
            let author_rating: Double?
            let is_published: Bool
        }
        try await supabase.from("venues")
            .update(Payload(
                name: name,
                description: description?.nilIfEmpty,
                address: address?.nilIfEmpty,
                latitude: latitude,
                longitude: longitude,
                author_rating: authorRating,
                is_published: isPublished
            ))
            .eq("id", value: id.uuidString)
            .execute()
    }

    func deleteVenue(id: UUID) async throws {
        try await supabase.from("venues")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    // MARK: - Dishes

    func createDish(
        venueId: UUID,
        name: String,
        description: String?,
        authorRating: Double?
    ) async throws -> Dish {
        struct Payload: Encodable {
            let venue_id: String
            let name: String
            let description: String?
            let author_rating: Double?
        }
        return try await supabase.from("dishes")
            .insert(Payload(
                venue_id: venueId.uuidString,
                name: name,
                description: description?.nilIfEmpty,
                author_rating: authorRating
            ))
            .select()
            .single()
            .execute()
            .value
    }

    func updateDish(id: UUID, name: String, description: String?, authorRating: Double?) async throws {
        struct Payload: Encodable {
            let name: String
            let description: String?
            let author_rating: Double?
        }
        try await supabase.from("dishes")
            .update(Payload(name: name, description: description?.nilIfEmpty, author_rating: authorRating))
            .eq("id", value: id.uuidString)
            .execute()
    }

    func deleteDish(id: UUID) async throws {
        try await supabase.from("dishes")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }

    // MARK: - Rating

    func recalculateVenueRating(venueId: UUID) async throws {
        let dishes: [Dish] = try await supabase.from("dishes")
            .select()
            .eq("venue_id", value: venueId.uuidString)
            .execute()
            .value
        let ratings = dishes.compactMap { $0.authorRating }
        guard !ratings.isEmpty else { return }
        let avg = ratings.reduce(0, +) / Double(ratings.count)

        struct Payload: Encodable { let author_rating: Double }
        try await supabase.from("venues")
            .update(Payload(author_rating: avg))
            .eq("id", value: venueId.uuidString)
            .execute()
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
