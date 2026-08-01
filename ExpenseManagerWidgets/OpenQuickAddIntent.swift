import AppIntents
import Foundation

/// Signals the main app to present the Quick Add sheet.
/// Sets a flag in the shared App Group UserDefaults; the main app reads it on foreground.
struct OpenQuickAddIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Expense"
    static let openAppWhenRun: Bool = true
    static var authenticationPolicy: IntentAuthenticationPolicy = .alwaysAllowed

    func perform() async throws -> some IntentResult {
        UserDefaults(suiteName: "group.com.gamebug.expmanager")?.set(true, forKey: "quickAddPending")
        return .result()
    }
}
