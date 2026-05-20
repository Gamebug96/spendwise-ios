//
//  ContentView.swift
//  ExpenseManager
//
//  Created by Gurditta Singh on 27/04/26.
//

import SwiftUI

struct ContentView: View {
    @Environment(TransactionStore.self) var store
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Group {
                if store.transactions.isEmpty {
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
                } else {
                    List(store.transactions) { transaction in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(transaction.category.capitalized)
                                    .font(.headline)
                                Text(transaction.timestamp, style: .time)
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

    private func drain() {
        let pending = PendingTransactions.drainAll()
        guard !pending.isEmpty else { return }
        for transaction in pending {
            store.add(transaction)
        }
    }
}

#Preview {
    ContentView()
        .environment(TransactionStore())
}
