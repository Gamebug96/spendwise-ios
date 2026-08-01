import AppIntents
import Dependencies
import Foundation

/// An open-ended category value that Siri can suggest from history or accept as free-form input.
struct CategoryEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Category"
    static var defaultQuery = CategoryQuery()

    var id: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(id)")
    }
}

struct CategoryQuery: EntityQuery, EntityStringQuery {
    /// Resolve previously-seen categories by their stored name.
    func entities(for identifiers: [String]) async throws -> [CategoryEntity] {
        identifiers.map { CategoryEntity(id: $0) }
    }

    /// Called when the user types or speaks a category name.
    /// Returns matching suggestions, or the raw input if nothing matches so any text is valid.
    func entities(matching string: String) async throws -> [CategoryEntity] {
        let trimmed = string.trimmingCharacters(in: .whitespaces)
        // Return all suggestions on empty input rather than nothing, so Siri
        // always has options to present instead of failing resolution.
        guard !trimmed.isEmpty else { return try await suggestedEntities() }
        let known = currentCategoryClient().loadAll()
        let matches = known.filter { $0.localizedStandardContains(trimmed) }
        var results = matches.map { CategoryEntity(id: $0) }
        // Always prepend the spoken value itself so any new category is valid.
        if !results.contains(where: { $0.id.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            results.insert(CategoryEntity(id: trimmed.capitalized), at: 0)
        }
        return results
    }

    /// Shown before the user starts typing — returns all previously used categories.
    func suggestedEntities() async throws -> [CategoryEntity] {
        currentCategoryClient().loadAll().map { CategoryEntity(id: $0) }
    }
}
