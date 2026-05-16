import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class VenueStore {
    static let shared = VenueStore()

    var venues: [Venue] = []
    var coverURLs: [UUID: URL] = [:]
    var isLoading: Bool = false
    var lastError: String?

    private var lastLoadedAt: Date?
    private var lastShowAll: Bool = false
    private var inflightTask: Task<Void, Never>?
    private var modelContext: ModelContext?

    private let repository = VenueRepository.shared
    private let freshness: TimeInterval = 60

    private init() {}

    /// Attach SwiftData context and hydrate from cache immediately.
    /// Safe to call multiple times — only first call hydrates.
    func attach(_ context: ModelContext) {
        guard modelContext == nil else { return }
        modelContext = context
        hydrateFromCache()
    }

    /// Entry point for views. Returns cached data instantly (via attach), refreshes from network when stale.
    func refresh(showAll: Bool, force: Bool = false) async {
        if let existing = inflightTask, lastShowAll == showAll {
            await existing.value
            return
        }
        if !force, !isStale(showAll: showAll), !venues.isEmpty {
            return
        }
        let task = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.performRefresh(showAll: showAll)
        }
        inflightTask = task
        await task.value
        inflightTask = nil
    }

    /// Force next refresh to hit the network (call after admin CRUD).
    func markStale() {
        lastLoadedAt = nil
    }

    // MARK: - Private

    private func isStale(showAll: Bool) -> Bool {
        guard let last = lastLoadedAt, lastShowAll == showAll else { return true }
        return Date().timeIntervalSince(last) > freshness
    }

    private func performRefresh(showAll: Bool) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let fetched = try await repository.fetchVenues(published: !showAll)
            let covers = try await repository.fetchCoverMedia(venueIds: fetched.map(\.id))
            venues = fetched
            coverURLs = covers.compactMapValues { $0.tinyThumbURL }
            lastError = nil
            lastLoadedAt = Date()
            lastShowAll = showAll
            persistCache(venues: fetched, covers: covers)
        } catch {
            lastError = error.localizedDescription
            print("VenueStore refresh error:", error)
        }
    }

    private func hydrateFromCache() {
        guard let context = modelContext else { return }
        do {
            let cached = try context.fetch(FetchDescriptor<VenueCache>(
                sortBy: [SortDescriptor(\VenueCache.name)]
            ))
            guard !cached.isEmpty else { return }
            venues = cached.map { $0.toVenue() }
            coverURLs = cached.reduce(into: [:]) { dict, item in
                if let path = item.coverStoragePath {
                    dict[item.id] = AppConfig.storageRenderURL(
                        path: path, width: 120, height: 120, quality: 85
                    )
                }
            }
        } catch {
            print("VenueStore hydrate error:", error)
        }
    }

    private func persistCache(venues: [Venue], covers: [UUID: Media]) {
        guard let context = modelContext else { return }
        do {
            try context.delete(model: VenueCache.self)
            for venue in venues {
                let coverPath = covers[venue.id]?.storagePath
                context.insert(VenueCache(from: venue, coverStoragePath: coverPath))
            }
            try context.save()
        } catch {
            print("VenueStore persist error:", error)
        }
    }
}
