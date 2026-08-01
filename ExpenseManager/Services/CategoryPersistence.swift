import Foundation
import OSLog

private nonisolated let categoryLogger = Logger(subsystem: "group.com.gamebug.expmanager", category: "CategoryPersistence")

/// Persists the list of known categories in the App Group container so both the
/// main app and the AppIntents background process can read and write it.
enum CategoryPersistence {
    private nonisolated static let key = "knownCategories"
    // Bump this value whenever the default list changes to force a re-seed.
    private nonisolated static let seededKey = "categoriesSeeded_v2"

    private nonisolated static let defaults: [String] = [
        "Food", "Transport", "Shopping", "Medical",
        "Entertainment", "Utilities", "Rent", "Other",
    ]

    /// Call once at app launch to populate suggestions before the user has any history.
    nonisolated static func seedIfNeeded() {
        guard let ud = UserDefaults(suiteName: "group.com.gamebug.expmanager"),
              !ud.bool(forKey: seededKey) else { return }
        ud.set(defaults, forKey: key)
        ud.set(true, forKey: seededKey)
    }

    nonisolated static func loadAll() -> [String] {
        guard let ud = UserDefaults(suiteName: "group.com.gamebug.expmanager") else {
            categoryLogger.error("Failed to open App Group UserDefaults for category load")
            return []
        }
        return ud.stringArray(forKey: key) ?? []
    }

    nonisolated static func save(_ category: String) {
        let normalized = category.trimmingCharacters(in: .whitespaces)
        guard !normalized.isEmpty,
              let ud = UserDefaults(suiteName: "group.com.gamebug.expmanager") else { return }
        var known = loadAll()
        guard !known.contains(where: { $0.caseInsensitiveCompare(normalized) == .orderedSame }) else { return }
        known.append(normalized)
        ud.set(known, forKey: key)
    }
}
