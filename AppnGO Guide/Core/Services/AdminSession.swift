import Foundation
import Observation

@Observable
final class AdminSession {
    var isAdmin: Bool = false
    private var backgroundedAt: Date?

    func activate() {
        isAdmin = true
        backgroundedAt = nil
    }

    func deactivate() {
        isAdmin = false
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
