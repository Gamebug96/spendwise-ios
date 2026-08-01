import Dependencies
import SwiftUI

struct QuickAddView: View {
    @Binding var isPresented: Bool
    @Environment(AuthStore.self) private var authStore

    @ObservationIgnored @Dependency(\.transactionClient) private var transactionClient
    @ObservationIgnored @Dependency(\.categoryClient) private var categoryClient

    @State private var amountText = ""
    @State private var selectedCategory = ""
    @State private var customCategoryText = ""
    @State private var isCustomCategory = false
    @State private var categories: [String] = []
    @FocusState private var amountFocused: Bool

    private var parsedAmount: Double? {
        Double(amountText).flatMap { $0 > 0 ? $0 : nil }
    }

    private var effectiveCategory: String {
        isCustomCategory
            ? customCategoryText.trimmingCharacters(in: .whitespaces)
            : selectedCategory
    }

    private var canLog: Bool {
        parsedAmount != nil && !effectiveCategory.isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                amountSection
                Divider().padding(.top, 8)
                categorySection
                    .padding(.top, 24)
                Spacer()
                logButton
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
            }
            .navigationTitle("Quick Add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .onAppear {
            categories = categoryClient.loadAll()
            selectedCategory = categories.first ?? ""
            amountFocused = true
        }
    }

    private var amountSection: some View {
        VStack(spacing: 4) {
            Text("Amount")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("₹")
                    .font(.system(size: 44, weight: .thin))
                    .foregroundStyle(.secondary)

                Text(amountText.isEmpty ? "0" : amountText)
                    .font(.system(size: 68, weight: .light, design: .rounded))
                    .foregroundStyle(amountText.isEmpty ? .tertiary : .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .center) {
                TextField("", text: $amountText)
                    .keyboardType(.decimalPad)
                    .focused($amountFocused)
                    .opacity(0.001)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 20)
    }

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Category")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Menu {
                ForEach(categories, id: \.self) { category in
                    Button {
                        selectedCategory = category
                        isCustomCategory = false
                    } label: {
                        if selectedCategory == category && !isCustomCategory {
                            Label(category.capitalized, systemImage: "checkmark")
                        } else {
                            Text(category.capitalized)
                        }
                    }
                }
                Divider()
                Button {
                    isCustomCategory = true
                    selectedCategory = ""
                } label: {
                    Label("New category…", systemImage: "plus")
                }
            } label: {
                HStack {
                    Text(isCustomCategory
                         ? "New category…"
                         : (selectedCategory.isEmpty ? "Select category" : selectedCategory.capitalized))
                        .foregroundStyle(isCustomCategory || selectedCategory.isEmpty ? .secondary : .primary)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(.quaternary, in: .rect(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            if isCustomCategory {
                TextField("Category name", text: $customCategoryText)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(.quaternary, in: .rect(cornerRadius: 12))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.words)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .padding(.horizontal, 24)
        .animation(.easeInOut(duration: 0.2), value: isCustomCategory)
    }

    private var logButton: some View {
        Button(action: logExpense) {
            HStack(spacing: 8) {
                Image(systemName: "indianrupeesign.circle.fill")
                    .font(.body)
                Text("Log Expense")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
        }
        .buttonStyle(LogButtonStyle(isEnabled: canLog))
        .disabled(!canLog)
        .animation(.easeInOut(duration: 0.15), value: canLog)
    }

    private func logExpense() {
        guard let amount = parsedAmount, !effectiveCategory.isEmpty else { return }
        guard case .authenticated(let userID) = authStore.phase else { return }

        categoryClient.save(effectiveCategory)

        Task {
            await transactionClient.logTransaction(userID, amount, effectiveCategory)
        }

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        isPresented = false
    }
}

private struct LogButtonStyle: ButtonStyle {
    let isEnabled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isEnabled ? .white : .secondary)
            .background(
                isEnabled
                    ? AnyShapeStyle(Color.accentColor)
                    : AnyShapeStyle(Color.secondary.opacity(0.2)),
                in: .rect(cornerRadius: 16)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}

#Preview {
    @Previewable @State var shown = true
    Color.clear
        .sheet(isPresented: $shown) {
            QuickAddView(isPresented: $shown)
                .environment(AuthStore())
        }
}
