import Dependencies
import SwiftUI

struct RootView: View {
    @Environment(AuthStore.self) var authStore
    @Environment(TransactionStore.self) var transactionStore
    @Environment(\.scenePhase) private var scenePhase

    @ObservationIgnored @Dependency(\.appSignalsClient) private var appSignalsClient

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
        guard appSignalsClient.consumeQuickAddRequest() else { return }
        showQuickAdd = true
    }
}
