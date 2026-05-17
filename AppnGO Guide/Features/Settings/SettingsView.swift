import SwiftUI

struct SettingsView: View {
    @Environment(AdminSession.self) private var adminSession
    @State private var showAdminAuth = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    // Long press on logo ≥ 3 s activates admin login
                    HStack {
                        Spacer()
                        Image(systemName: "fork.knife.circle.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(.blue)
                            .onLongPressGesture(minimumDuration: 3) {
                                if !adminSession.isAdmin && !adminSession.isRestoringSession {
                                    showAdminAuth = true
                                }
                            }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    .padding(.vertical, 8)
                }

                if adminSession.isAdmin {
                    Section("Admin") {
                        Label("Admin mode active", systemImage: "checkmark.shield.fill")
                            .foregroundStyle(.green)
                        NavigationLink(destination: AdminDashboardView()) {
                            Label("Manage content", systemImage: "square.and.pencil")
                        }
                        Button("Exit admin mode", role: .destructive) {
                            adminSession.deactivate()
                        }
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    Text("A curated guide to the best places in town")
                        .foregroundStyle(.secondary)
                        .font(.footnote)
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showAdminAuth) {
                AdminAuthView()
            }
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }
}
