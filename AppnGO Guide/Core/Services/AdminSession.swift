import Foundation
import Observation
import Supabase

@Observable
final class AdminSession {
    var isAdmin: Bool = false
    var isRestoringSession: Bool = true
    private var backgroundedAt: Date?

    init() {
        Task { await restoreSessionIfNeeded() }
    }

    private func restoreSessionIfNeeded() async {
        defer { isRestoringSession = false }
        guard (try? await supabase.auth.session) != nil else { return }
        let isAdminUser: Bool = (try? await supabase
            .rpc("is_admin")
            .execute()
            .value) ?? false
        isAdmin = isAdminUser
    }

    func login(email: String, password: String) async throws {
        try await supabase.auth.signIn(email: email, password: password)

        let isAdminUser: Bool = (try? await supabase
            .rpc("is_admin")
            .execute()
            .value) ?? false

        guard isAdminUser else {
            try? await supabase.auth.signOut()
            throw AdminAuthError.notAdmin
        }

        isAdmin = true
    }

    func deactivate() {
        isAdmin = false
        backgroundedAt = nil
        Task { try? await supabase.auth.signOut() }
    }

    func handleBackground() {
        guard isAdmin else { return }
        backgroundedAt = Date()
    }

    func handleForeground() {
        guard let bg = backgroundedAt else { return }
        // Lock the UI after 5 min in background but keep the Supabase session alive
        // so AdminAuthView can auto-restore without credentials.
        if Date().timeIntervalSince(bg) > 5 * 60 {
            isAdmin = false
        }
        backgroundedAt = nil
    }
}

enum AdminAuthError: LocalizedError {
    case notAdmin

    var errorDescription: String? {
        "No admin privileges"
    }
}
