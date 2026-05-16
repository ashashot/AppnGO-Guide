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
        authorRating: Int?,
        cleanlinessRating: Int?,
        isPublished: Bool,
        categoryIds: [String],
        userId: String?
      ) async throws -> Venue {
        struct Payload: Encodable {
            let city_id: String
            let name: String
            let description: String?
            let address: String?
            let latitude: Double
            let longitude: Double
            let author_rating: Int?
            let cleanliness_rating: Int?
            let is_published: Bool
            let user_id: String?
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
                cleanliness_rating: cleanlinessRating,
                is_published: isPublished,
                user_id: userId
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

    @discardableResult
    func updateVenue(
        id: UUID,
        cityId: UUID,
        name: String,
        description: String?,
        address: String?,
        latitude: Double,
        longitude: Double,
        authorRating: Int?,
        cleanlinessRating: Int?,
        isPublished: Bool,
        categoryIds: [String]? = nil,
        userId: String?
      ) async throws -> Venue {
        struct Payload: Encodable {
            let city_id: String
            let name: String
            let description: String?
            let address: String?
            let latitude: Double
            let longitude: Double
            let author_rating: Int?
            let cleanliness_rating: Int?
            let is_published: Bool
            let user_id: String?
         }
        let updated: Venue = try await supabase.from("venues")
             .update(Payload(
                city_id: cityId.uuidString,
                name: name,
                description: description?.nilIfEmpty,
                address: address?.nilIfEmpty,
                latitude: latitude,
                longitude: longitude,
                author_rating: authorRating,
                cleanliness_rating: cleanlinessRating,
                is_published: isPublished,
                user_id: userId
             ))
             .eq("id", value: id.uuidString)
             .select()
             .single()
             .execute()
             .value

        if let categoryIds {
            try await supabase.from("venue_categories")
                 .delete()
                 .eq("venue_id", value: id.uuidString)
                 .execute()
            if !categoryIds.isEmpty {
                struct Link: Encodable {
                    let venue_id: String
                    let category_id: String
                 }
                let links = categoryIds.map { Link(venue_id: id.uuidString, category_id: $0) }
                try await supabase.from("venue_categories").insert(links).execute()
             }
         }

        return updated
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
        authorRating: Int?
      ) async throws -> Dish {
        struct Payload: Encodable {
            let venue_id: String
            let name: String
            let description: String?
            let author_rating: Int?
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

    @discardableResult
    func updateDish(id: UUID, name: String, description: String?, authorRating: Int?) async throws -> Dish {
        struct Payload: Encodable {
            let name: String
            let description: String?
            let author_rating: Int?
         }
        return try await supabase.from("dishes")
             .update(Payload(name: name, description: description?.nilIfEmpty, author_rating: authorRating))
             .eq("id", value: id.uuidString)
             .select()
             .single()
             .execute()
             .value
     }

    func deleteDish(id: UUID) async throws {
        try await supabase.from("dishes")
             .delete()
             .eq("id", value: id.uuidString)
             .execute()
     }

     // MARK: - Rating

     // Calls a Postgres function that recalculates computed_rating:
     // bayesian(dishes) × 0.5 + author_rating × 0.3 + cleanliness_rating × 0.2
    func recalculateVenueRating(venueId: UUID) async throws {
        struct Params: Encodable { let p_venue_id: String }
        try await supabase
             .rpc("recalculate_venue_rating", params: Params(p_venue_id: venueId.uuidString))
             .execute()
     }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
