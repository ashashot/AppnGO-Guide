import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Places", systemImage: "fork.knife") {
                VenueListView()
            }
            Tab("Map", systemImage: "map") {
                MapView()
            }
            Tab("Settings", systemImage: "gearshape") {
                SettingsView()
            }
            Tab(role: .search) {
                SearchView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(AdminSession())
}
