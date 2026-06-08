import Dependencies
import Foundation
import UniformTypeIdentifiers

@Observable
@MainActor
final class ReviewTransactionsViewModel: Identifiable {
    enum State {
        case parsing
        case loaded([ImportedTransaction])
        case submitting
        case done
        case failed(String)
    }

    let id = UUID()

    private(set) var state: State = .parsing
    private(set) var bankName: String = "your bank"

    var transactions: [ImportedTransaction] {
        guard case .loaded(let items) = state else { return [] }
        return items
    }

    var selectedCount: Int { transactions.filter(\.isSelected).count }
    var totalCount: Int { transactions.count }
    var selectedTotal: Double { transactions.filter(\.isSelected).reduce(0) { $0 + $1.amount } }
    var allSelected: Bool { !transactions.isEmpty && transactions.allSatisfy(\.isSelected) }
    var isSubmitting: Bool { if case .submitting = state { true } else { false } }

    @ObservationIgnored @Dependency(\.transactionClient) private var transactionClient

    func load(
        data: Data,
        contentType: UniformTypeIdentifiers.UTType,
        fileName: String,
        cycleStart: Date? = nil,
        cycleEnd: Date? = nil
    ) async {
        state = .parsing
        bankName = deriveBankName(from: fileName)
        do {
            let items = try StatementParser.parse(
                data: data,
                contentType: contentType,
                cycleStart: cycleStart,
                cycleEnd: cycleEnd
            )
            state = .loaded(items)
        } catch {
            state = .failed("Could not read the statement. Please try a different file.")
        }
    }

    func toggle(_ item: ImportedTransaction) {
        guard case .loaded(var items) = state else { return }
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isSelected.toggle()
        state = .loaded(items)
    }

    func toggleSelectAll() {
        guard case .loaded(var items) = state else { return }
        let newValue = !allSelected
        for index in items.indices {
            items[index].isSelected = newValue
        }
        state = .loaded(items)
    }

    func submit(userID: UUID) async {
        guard case .loaded(let items) = state else { return }
        let selected = items.filter(\.isSelected)
        guard !selected.isEmpty else { return }
        state = .submitting
        do {
            _ = try await transactionClient.batchImport(userID, selected)
            state = .done
        } catch {
            state = .failed("Import failed. Please try again.")
        }
    }

    // MARK: - Private

    private func deriveBankName(from fileName: String) -> String {
        let name = (fileName as NSString).deletingPathExtension
        let cleaned = name
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "-", with: " ")
        return cleaned.isEmpty ? "your bank" : cleaned
    }
}
