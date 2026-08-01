import Foundation

struct Transaction: Identifiable, Codable {
    let id: UUID
    let amount: Double
    let category: String
    let timestamp: Date

    nonisolated init(amount: Double, category: String, id: UUID = UUID(), timestamp: Date = Date()) {
        self.id = id
        self.amount = amount
        self.category = category
        self.timestamp = timestamp
    }

    private enum CodingKeys: String, CodingKey {
        case id, amount, category, timestamp
    }

    nonisolated init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        amount = try container.decode(Double.self, forKey: .amount)
        category = try container.decode(String.self, forKey: .category)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
    }

    nonisolated func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(amount, forKey: .amount)
        try container.encode(category, forKey: .category)
        try container.encode(timestamp, forKey: .timestamp)
    }
}
