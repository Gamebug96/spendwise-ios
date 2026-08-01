import Dependencies
import SwiftUI

struct ContentView: View {
    @Environment(TransactionStore.self) var store
    @Environment(AuthStore.self) var authStore
    @Environment(\.scenePhase) private var scenePhase

    @ObservationIgnored @Dependency(\.transactionClient) private var transactionClient
    @ObservationIgnored @Dependency(\.apiClient) private var apiClient
    @ObservationIgnored @Dependency(\.pendingTransactionsClient) private var pendingTransactionsClient

    @State private var isSummaryLoading = false
    @State private var summaryLoadFailed = false
    @State private var showBudgetSetup = false

    var body: some View {
        NavigationStack {
            Group {
                if isSummaryLoading {
                    skeletonList
                } else if summaryLoadFailed {
                    summaryErrorState
                } else if store.transactions.isEmpty && store.latestSnapshot == nil {
                    emptyState
                } else {
                    transactionList
                }
            }
            .navigationTitle("Expenses")
        }
        .task {
            async let summary: Void = loadSummary()
            async let transactions: Void = loadTransactions()
            _ = await (summary, transactions)
        }
        .task(id: authStore.phase) { await drain() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await drain() }
        }
        .sheet(isPresented: $showBudgetSetup) {
            if case .authenticated(let userID) = authStore.phase {
                BudgetSetupView(userID: userID) { savedBudget in
                    showBudgetSetup = false
                    // Refresh summary so the budget header reflects the new limit.
                    Task { await loadSummary() }
                }
            }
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

    // MARK: - Content States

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

    private var skeletonList: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Remaining Budget")
                        Spacer()
                        Text("₹00,000")
                    }
                    ProgressView(value: 0.5)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }

            ForEach(0 ..< 5, id: \.self) { _ in
                HStack {
                    Circle()
                        .frame(width: 8, height: 8)
                        .padding(.horizontal, 4)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Loading expense")
                        Text("Just now")
                    }
                    Spacer()
                    Text("₹0,000")
                }
                .padding(.vertical, 4)
            }
        }
        .redacted(reason: .placeholder)
        .allowsHitTesting(false)
    }

    private var summaryErrorState: some View {
        ContentUnavailableView {
            Label("Couldn't Load Budget", systemImage: "wifi.slash")
        } description: {
            Text("Check your connection and try again.")
        } actions: {
            Button("Retry") {
                Task { await loadSummary() }
            }
            .buttonStyle(.borderedProminent)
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

    // MARK: - Data Loading

    private func loadSummary() async {
        guard case .authenticated(let userID) = authStore.phase else { return }
        isSummaryLoading = true
        summaryLoadFailed = false
        defer { isSummaryLoading = false }

        do {
            let result = try await apiClient.getSummary(userID)
            store.updateSnapshot(result.budget.toDomain())
            if result.budget.lifestyleBudgetDecimal == 0 {
                showBudgetSetup = true
            }
        } catch {
            summaryLoadFailed = true
        }
    }

    private func loadTransactions() async {
        guard case .authenticated(let userID) = authStore.phase else { return }
        await transactionClient.loadTransactions(userID)
    }

    private func drain() async {
        guard case .authenticated(let userID) = authStore.phase else { return }
        while let transaction = pendingTransactionsClient.dequeueFirst() {
            await transactionClient.logTransaction(userID, transaction.amount, transaction.note)
        }
    }
}

#Preview {
    ContentView()
        .environment(TransactionStore())
        .environment(AuthStore())
}
