import Foundation
import PDFKit
import UniformTypeIdentifiers

enum StatementParser {
    enum ParseError: Error {
        case unsupportedType
        case unreadableData
    }

    static func parse(
        data: Data,
        contentType: UTType,
        cycleStart: Date? = nil,
        cycleEnd: Date? = nil
    ) throws -> [ImportedTransaction] {
        let text: String
        if contentType.conforms(to: .pdf) {
            guard let pdf = PDFDocument(data: data) else { throw ParseError.unreadableData }
            text = (0 ..< pdf.pageCount)
                .compactMap { pdf.page(at: $0)?.string }
                .joined(separator: "\n")
        } else if contentType.conforms(to: .commaSeparatedText) {
            guard let decoded = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
                throw ParseError.unreadableData
            }
            text = decoded
        } else {
            throw ParseError.unsupportedType
        }

        return parseText(text, cycleStart: cycleStart, cycleEnd: cycleEnd)
    }

    // MARK: - Private

    private static let dateAliases: Set<String> = [
        "txn date", "value date", "date", "transaction date", "posting date"
    ]

    private static let narrationAliases: Set<String> = [
        "narration", "description", "particulars", "remarks", "details"
    ]

    private static let debitAliases: Set<String> = [
        "debit", "withdrawal", "withdrawal amt", "debit amount", "dr",
        "withdrawal (dr.)", "debit (dr.)"
    ]

    private static let creditAliases: Set<String> = [
        "credit", "deposit", "deposit amt", "credit amount", "cr",
        "deposit (cr.)", "credit (cr.)"
    ]

    /// Narration substrings that flag non-discretionary transactions to exclude.
    private static let blocklist: [String] = [
        "salary", "payroll", "stipend",
        "emi", "loan", "mortgage",
        "sip", "mutual fund", "invest", "nav",
        "insurance", "lic", "premium",
        "rent", "maintenance",
        "neft", "rtgs",
        "standing order", "autopay", "ecs", "nach",
        "dividend", "interest", "refund", "cashback",
        "recharge", "utility", "electricity", "water bill", "gas bill",
        "broadband", "internet bill"
    ]

    private static func parseText(
        _ text: String,
        cycleStart: Date?,
        cycleEnd: Date?
    ) -> [ImportedTransaction] {
        let lines = text
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard !lines.isEmpty else { return [] }

        var dateIndex: Int?
        var narrationIndex: Int?
        var debitIndex: Int?
        var creditIndex: Int?
        var headerLineIndex: Int?

        for (lineIdx, line) in lines.enumerated() {
            let cols = splitColumns(line)
            guard cols.count >= 2 else { continue }
            var foundAny = false

            for (colIdx, col) in cols.enumerated() {
                let lower = col.lowercased().trimmingCharacters(in: .whitespaces)
                if dateAliases.contains(lower) {
                    dateIndex = colIdx; foundAny = true
                } else if narrationAliases.contains(lower) {
                    narrationIndex = colIdx; foundAny = true
                } else if debitAliases.contains(lower) {
                    debitIndex = colIdx; foundAny = true
                } else if creditAliases.contains(lower) {
                    creditIndex = colIdx; foundAny = true
                }
            }

            if foundAny {
                headerLineIndex = lineIdx
                break
            }
        }

        let startLine = (headerLineIndex ?? -1) + 1
        var results: [ImportedTransaction] = []

        for line in lines[startLine...] {
            let cols = splitColumns(line)
            guard cols.count >= 2 else { continue }

            // Debit column must be present and positive.
            let rawDebit = debitIndex.flatMap { $0 < cols.count ? cols[$0] : nil } ?? ""
            guard let debitAmount = parseAmount(rawDebit), debitAmount > 0 else { continue }

            // Skip pure credit rows (income/refund rows where credit is populated and debit is zero).
            if let ci = creditIndex, ci < cols.count,
               let creditAmount = parseAmount(cols[ci]), creditAmount > 0, debitAmount == 0 {
                continue
            }

            let rawNarration = narrationIndex.flatMap { $0 < cols.count ? cols[$0] : nil } ?? ""
            let narration = rawNarration.trimmingCharacters(in: .whitespaces)

            // Blocklist filter — drop salary, EMIs, SIPs, utilities, etc.
            let narrationLower = narration.lowercased()
            if blocklist.contains(where: { narrationLower.localizedStandardContains($0) }) {
                continue
            }

            let rawDate = dateIndex.flatMap { $0 < cols.count ? cols[$0] : nil } ?? ""
            let date = parseDate(rawDate) ?? .now

            // Cycle window filter — drop rows outside the user's current spend cycle.
            if let start = cycleStart, let end = cycleEnd {
                guard date >= start && date <= end else { continue }
            }

            let merchant = extractMerchant(from: narration)

            results.append(ImportedTransaction(
                id: UUID(),
                merchant: merchant.isEmpty ? "Unknown" : merchant,
                amount: debitAmount,
                date: date,
                isSelected: true
            ))
        }

        return results.sorted { $0.date > $1.date }
    }

    private static func splitColumns(_ line: String) -> [String] {
        if line.contains(",") {
            return line.components(separatedBy: ",")
        }
        return line.components(separatedBy: "\t")
    }

    private static func parseAmount(_ raw: String) -> Double? {
        let cleaned = raw
            .replacing("₹", with: "")
            .replacing(",", with: "")
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty else { return nil }
        return Double(cleaned)
    }

    private static func parseDate(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        let locale = Locale(identifier: "en_US_POSIX")
        let strategies: [Date.ParseStrategy] = [
            .init(
                format: "\(day: .twoDigits)/\(month: .twoDigits)/\(year: .defaultDigits)",
                locale: locale,
                timeZone: .current
            ),
            .init(
                format: "\(day: .twoDigits)-\(month: .twoDigits)-\(year: .defaultDigits)",
                locale: locale,
                timeZone: .current
            ),
            .init(
                format: "\(year: .defaultDigits)-\(month: .twoDigits)-\(day: .twoDigits)",
                locale: locale,
                timeZone: .current
            ),
            .init(
                format: "\(day: .twoDigits) \(month: .abbreviated) \(year: .defaultDigits)",
                locale: locale,
                timeZone: .current
            ),
            .init(
                format: "\(day: .twoDigits)-\(month: .abbreviated)-\(year: .defaultDigits)",
                locale: locale,
                timeZone: .current
            ),
            .init(
                format: "\(day: .twoDigits)/\(month: .abbreviated)/\(year: .defaultDigits)",
                locale: locale,
                timeZone: .current
            ),
        ]
        for strategy in strategies {
            if let date = try? Date(trimmed, strategy: strategy) { return date }
        }
        return try? Date(trimmed, strategy: .iso8601)
    }

    /// Extracts a readable merchant name from a raw bank narration string.
    ///
    /// - UPI: "UPI/Zomato/payment" → "Zomato"
    /// - PCD/PCI: "PCD/ref/Swiggy" → "Swiggy"
    /// - Anything else: narration trimmed as-is.
    private static func extractMerchant(from narration: String) -> String {
        let parts = narration.components(separatedBy: "/")
        let tag = parts[0].trimmingCharacters(in: .whitespaces).uppercased()
        if tag == "UPI", parts.count > 1 {
            return parts[1].trimmingCharacters(in: .whitespaces)
        }
        if (tag == "PCD" || tag == "PCI"), parts.count > 2 {
            return parts[2].trimmingCharacters(in: .whitespaces)
        }
        return narration.trimmingCharacters(in: .whitespaces)
    }
}
