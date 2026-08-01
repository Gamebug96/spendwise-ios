import Dependencies
import SwiftUI

struct ContentView: View {
    @Environment(TransactionStore.self) var store
    @Environment(AuthStore.self) var authStore
    @Environment(\.scenePhase) private var scenePhase

    @ObservationIgnored @Dependency(\.transactionClient) private var transactionClient

    var body: some View {
        NavigationStack {
            Group {
                if store.transactions.isEmpty && store.latestSnapshot == nil {
                    emptyState
                } else {
                    transactionList
                }
            }
            .navigationTitle("Expenses")
        }
        .task { drain() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            drain()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "indianrupeesign.circle")
                .font(.system(size: 52))
                .foregroundStyle(.tint)
            Text("No transactions yet")
                .font(.headline)
            Label("Say \"Expense Manager expense\" to Siri", systemImage: "mic")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var transactionList: some View {
        List {
            if let snapshot = store.latestSnapshot {
                budgetHeader(snapshot)
            }

            ForEach(store.transactions) { transaction in
                transactionRow(transaction)
            }
        }
    }

    private func budgetHeader(_ snapshot: BudgetSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Remaining Budget")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(snapshot.remainingBudget, format: .currency(code: "INR"))
                    .font(.headline)
            }

            ProgressView(value: min(snapshot.budgetUsedPercent / 100, 1.0))
                .tint(progressColor(for: snapshot.budgetUsedPercent))
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func progressColor(for percent: Double) -> Color {
        if percent >= 90 { .red }
        else if percent >= 70 { .orange }
        else { .green }
    }

    private func transactionRow(_ transaction: Transaction) -> some View {
        HStack {
            syncIndicator(transaction)

            VStack(alignment: .leading, spacing: 2) {
                Text((transaction.note ?? "Expense").capitalized)
                    .font(.headline)
                Text(transaction.createdAt, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text(transaction.amount, format: .currency(code: "INR"))
                .font(.headline)
                .foregroundStyle(.tint)
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private func syncIndicator(_ transaction: Transaction) -> some View {
        switch transaction.syncState {
        case .pending:
            ProgressView()
                .controlSize(.mini)
                .frame(width: 16, height: 16)

        case .synced:
            Circle()
                .fill(transaction.status?.color ?? .gray)
                .frame(width: 8, height: 8)
                .padding(.horizontal, 4)

        case .failed:
            Button {
                guard case .authenticated(let userID) = authStore.phase else { return }
                Task {
                    await transactionClient.retryTransaction(userID, transaction)
                }
            } label: {
                Image(systemName: "exclamationmark.arrow.circlepath")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(width: 16, height: 16)
            }
            .buttonStyle(.plain)
        }
    }

    private func drain() {
        let pending = PendingTransactions.drainAll()
        guard !pending.isEmpty else { return }
        guard case .authenticated(let userID) = authStore.phase else { return }

        for transaction in pending {
            Task {
                await transactionClient.logTransaction(userID, transaction.amount, transaction.note)
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(TransactionStore())
        .environment(AuthStore())
}
