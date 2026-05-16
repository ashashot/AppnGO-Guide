//
//  AppnGO_GuideApp.swift
//  AppnGO Guide
//
//  Created by mwork on 5/12/26.
//

import SwiftUI
import SwiftData

@main
struct AppnGO_GuideApp: App {
    @State private var adminSession = AdminSession()
    @Environment(\.scenePhase) private var scenePhase

    let sharedModelContainer: ModelContainer

    init() {
        let schema = Schema([VenueCache.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            sharedModelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        MainActor.assumeIsolated {
            VenueStore.shared.attach(sharedModelContainer.mainContext)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(adminSession)
        }
        .modelContainer(sharedModelContainer)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background: adminSession.handleBackground()
            case .active:     adminSession.handleForeground()
            default:          break
            }
        }
    }
}
