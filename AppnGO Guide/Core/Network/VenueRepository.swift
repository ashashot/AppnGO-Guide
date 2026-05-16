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
             .order("created_at")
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

    func fetchCoverMedia(venueIds: [UUID]) async throws -> [UUID: Media] {
        guard !venueIds.isEmpty else { return [:] }
        let ids = venueIds.map { $0.uuidString }
        let items: [Media] = try await supabase
             .from("media")
             .select()
             .eq("entity_type", value: "venue")
             .in("entity_id", values: ids)
             .order("sort_order")
             .execute()
             .value
        var result: [UUID: Media] = [:]
        for item in items where result[item.entityId] == nil {
            result[item.entityId] = item
         }
        return result
     }

    func fetchMediaGrouped(entityType: String, entityIds: [UUID]) async throws -> [UUID: [Media]] {
        guard !entityIds.isEmpty else { return [:] }
        let ids = entityIds.map { $0.uuidString }
        let items: [Media] = try await supabase
             .from("media")
             .select()
             .eq("entity_type", value: entityType)
             .in("entity_id", values: ids)
             .order("sort_order")
             .execute()
             .value
        return Dictionary(grouping: items, by: \.entityId)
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

    func fetchVenueCategories(venueId: UUID) async throws -> [String] {
        struct Link: Decodable { let category_id: String }
        let links: [Link] = try await supabase.from("venue_categories")
             .select("category_id")
             .eq("venue_id", value: venueId.uuidString)
             .execute()
             .value
        return links.map(\.category_id)
     }

    func searchVenues(query: String, published: Bool = true) async throws -> [Venue] {
        guard let tsquery = Self.tsquery(from: query) else { return [] }
        var request = supabase.from("venues")
             .select()
             .textSearch("search_vector", query: tsquery, config: "simple")
        if published {
            request = request.eq("is_published", value: true)
         }
        return try await request.order("name").execute().value
     }

    func searchDishes(query: String) async throws -> [Dish] {
        guard let tsquery = Self.tsquery(from: query) else { return [] }
        return try await supabase.from("dishes")
             .select()
             .textSearch("search_vector", query: tsquery, config: "simple")
             .order("name")
             .execute()
             .value
     }

    func fetchAuthorName(venueId: UUID) async throws -> String? {
        struct VenueMini: Decodable {
            let user_id: String?
         }
        let mini: VenueMini = try await supabase.from("venues")
             .select("user_id")
             .eq("id", value: venueId.uuidString)
             .single()
             .execute()
             .value

        guard let userId = mini.user_id else { return nil }

        let result: String? = try await supabase
             .rpc("get_user_display_name", params: ["p_user_id": userId])
             .execute()
             .value

        return result
     }

    private static func tsquery(from input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let tokens = trimmed
             .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
             .filter { !$0.isEmpty }
             .map { "\($0):*" }
        guard !tokens.isEmpty else { return nil }
        return tokens.joined(separator: " & ")
     }
}
