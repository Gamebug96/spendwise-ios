import SwiftUI

struct RootView: View {
    @Environment(AuthStore.self) var authStore
    @Environment(TransactionStore.self) var transactionStore
    @Environment(\.scenePhase) private var scenePhase

    @State private var showQuickAdd = false

    var body: some View {
        switch authStore.phase {
        case .loading:
            ProgressView("Signing in…")

        case .authenticated:
            ContentView()
                .environment(transactionStore)
                .environment(authStore)
                .sheet(isPresented: $showQuickAdd) {
                    QuickAddView(isPresented: $showQuickAdd)
                        .environment(authStore)
                }
                .onOpenURL { url in
                    if url.scheme == "expensemanager" && url.host == "quickadd" {
                        showQuickAdd = true
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    checkQuickAddPending()
                }

        case .failed(let error):
            ContentUnavailableView {
                Label("Unable to Sign In", systemImage: "wifi.slash")
            } description: {
                Text(error.localizedDescription)
            } actions: {
                Button("Retry") {
                    Task { await authStore.resolve() }
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func checkQuickAddPending() {
        guard let ud = UserDefaults(suiteName: PendingTransactions.appGroupID),
              ud.bool(forKey: "quickAddPending") else { return }
        ud.set(false, forKey: "quickAddPending")
        showQuickAdd = true
    }
}
