import Foundation
import Observation
import Supabase

@Observable
final class AdminSession {
    var isAdmin: Bool = false
    private var backgroundedAt: Date?

    func login(email: String, password: String) async throws {
        let session = try await supabase.auth.signIn(email: email, password: password)

        struct UserRole: Decodable { let role: String }

        let isAdminUser: Bool
        do {
            let row: UserRole = try await supabase
                .from("users")
                .select("role")
                .eq("id", value: session.user.id.uuidString)
                .single()
                .execute()
                .value
            isAdminUser = (row.role == "admin")
        } catch {
            isAdminUser = false
        }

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
        "Нет прав администратора"
    }
}
