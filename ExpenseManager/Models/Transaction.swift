import Foundation
import SwiftUI

nonisolated enum TransactionStatus: String, Codable, Sendable {
    case safe
    case warning
    case block

    var color: Color {
        switch self {
        case .safe: .green
        case .warning: .orange
        case .block: .red
        }
    }
}

nonisolated enum SyncState: Codable, Sendable {
    case pending
    case synced
    case failed
}

nonisolated struct Transaction: Identifiable, Codable, Sendable {
    let id: UUID
    let amount: Double
    let note: String?
    var status: TransactionStatus?
    var wasAware: Bool?
    var awarenessNote: String?
    let createdAt: Date
    var syncState: SyncState

    nonisolated init(amount: Double, note: String?, id: UUID = UUID(), createdAt: Date = .now) {
        self.id = id
        self.amount = amount
        self.note = note
        self.status = nil
        self.wasAware = nil
        self.awarenessNote = nil
        self.createdAt = createdAt
        self.syncState = .pending
    }

    nonisolated init(
        id: UUID,
        amount: Double,
        note: String?,
        status: TransactionStatus?,
        wasAware: Bool?,
        awarenessNote: String?,
        createdAt: Date
    ) {
        self.id = id
        self.amount = amount
        self.note = note
        self.status = status
        self.wasAware = wasAware
        self.awarenessNote = awarenessNote
        self.createdAt = createdAt
        self.syncState = .synced
    }
}
