//
//  ContentView.swift
//  AppnGO Guide
//
//  Created by mwork on 5/12/26.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            VenueListView()
                .tabItem {
                    Label("Places", systemImage: "fork.knife")
                }

            MapView()
                .tabItem {
                    Label("Map", systemImage: "map")
                }

            Text("Search")
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}

#Preview {
    ContentView()
        .environment(AdminSession())
}
