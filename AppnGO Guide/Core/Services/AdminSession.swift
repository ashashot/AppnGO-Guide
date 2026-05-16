import Foundation
import Observation
import Supabase

@Observable
final class AdminSession {
    var isAdmin: Bool = false
    private var backgroundedAt: Date?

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
        if Date().timeIntervalSince(bg) > 5 * 60 {
            deactivate()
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
