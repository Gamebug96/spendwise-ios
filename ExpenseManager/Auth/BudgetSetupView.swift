import Dependencies
import SwiftUI

/// Sheet presented when a user has never set their monthly lifestyle budget.
/// Non-dismissible — user must save a valid positive amount to proceed.
struct BudgetSetupView: View {
    let userID: UUID
    /// Called after the budget is successfully saved on the server.
    let onBudgetSaved: (Decimal) -> Void

    @ObservationIgnored @Dependency(\.apiClient) private var apiClient

    @State private var amountText = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    private var parsedAmount: Decimal? {
        guard let value = Decimal(string: amountText), value > 0 else { return nil }
        return value
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "indianrupeesign.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.tint)

                    Text("Set Your Monthly Budget")
                        .font(.title2.bold())

                    Text("Enter your total discretionary spending limit for each month. You can update this later.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Monthly Limit (₹)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField("e.g. 15000", text: $amountText)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)

                    if let error = errorMessage {
                        Label(error, systemImage: "exclamationmark.circle")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal)

                Button {
                    Task { await save() }
                } label: {
                    Group {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Save & Continue")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(parsedAmount == nil || isSaving)
                .padding(.horizontal)
            }
            .padding(.top, 32)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .navigationTitle("Monthly Budget")
            .navigationBarTitleDisplayMode(.inline)
            .interactiveDismissDisabled(true)
        }
    }

    private func save() async {
        guard let amount = parsedAmount else { return }
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            _ = try await apiClient.updateUser(
                userID,
                UserUpdateRequest(lifestyleBudget: amount, cycleStartDay: nil)
            )
            onBudgetSaved(amount)
        } catch {
            errorMessage = "Failed to save. Please try again."
        }
    }
}

#Preview {
    BudgetSetupView(userID: UUID(), onBudgetSaved: { _ in })
}
