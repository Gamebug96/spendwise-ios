import AppIntents
import Dependencies
import Foundation

/// An open-ended category value that Siri can suggest from history or accept as free-form input.
struct CategoryEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Category"
    static let defaultQuery = CategoryQuery()

    var id: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(id)")
    }
}

struct CategoryQuery: EntityQuery, EntityStringQuery {
    private static let suggestionLimit = 10

    /// Resolve previously-seen categories by their stored name.
    func entities(for identifiers: [String]) async throws -> [CategoryEntity] {
        identifiers.map { CategoryEntity(id: $0) }
    }

    /// Called when the user types or speaks a category name.
    /// Known matches are ranked first; the spoken/typed value itself is appended
    /// last (only if it isn't already a known category) so any new category stays valid
    /// without ever outranking a real match.
    func entities(matching string: String) async throws -> [CategoryEntity] {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        // Return all suggestions on empty input rather than nothing, so Siri
        // always has options to present instead of failing resolution.
        guard !trimmed.isEmpty else { return try await suggestedEntities() }

        let known = currentCategoryClient().loadAll().sorted()
        let matches = known.filter { $0.localizedStandardContains(trimmed) }
        var results = matches.map { CategoryEntity(id: $0) }

        let isKnown = known.contains { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        if !isKnown {
            results.append(CategoryEntity(id: trimmed.capitalized))
        }
        return Array(results.prefix(Self.suggestionLimit))
    }

    /// Shown before the user starts typing — returns previously used categories.
    func suggestedEntities() async throws -> [CategoryEntity] {
        currentCategoryClient().loadAll()
            .sorted()
            .prefix(Self.suggestionLimit)
            .map { CategoryEntity(id: $0) }
    }
}
