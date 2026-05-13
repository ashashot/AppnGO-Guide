import Foundation
import Supabase

final class VenueRepository {
    static let shared = VenueRepository()

    func fetchVenues(cityId: UUID? = nil, published: Bool = true) async throws -> [Venue] {
        var query = supabase.from("venues").select()

        if published {
            query = query.eq("is_published", value: true)
        }
        if let cityId {
            query = query.eq("city_id", value: cityId.uuidString)
        }
        return try await query.order("name").execute().value
    }

    func fetchVenue(id: UUID) async throws -> Venue {
        try await supabase.from("venues")
            .select()
            .eq("id", value: id.uuidString)
            .single()
            .execute()
            .value
    }

    func fetchDishes(venueId: UUID) async throws -> [Dish] {
        try await supabase.from("dishes")
            .select()
            .eq("venue_id", value: venueId.uuidString)
            .order("sort_order")
            .execute()
            .value
    }

    func fetchMedia(entityType: String, entityId: UUID) async throws -> [Media] {
        try await supabase.from("media")
            .select()
            .eq("entity_type", value: entityType)
            .eq("entity_id", value: entityId.uuidString)
            .order("sort_order")
            .execute()
            .value
    }

    func fetchCities() async throws -> [City] {
        try await supabase.from("cities")
            .select()
            .order("sort_order")
            .execute()
            .value
    }

    func fetchCategories() async throws -> [Category] {
        try await supabase.from("categories")
            .select()
            .order("sort_order")
            .execute()
            .value
    }
}
