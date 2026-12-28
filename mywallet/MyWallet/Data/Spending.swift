import Foundation
import SwiftData

/// Month totals read straight from the database.
enum Spending {
    static func monthInterval(containing date: Date, calendar: Calendar = .current) -> DateInterval {
        calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 0)
    }

    static func entries(in interval: DateInterval, context: ModelContext) -> [LedgerEntry] {
        let start = interval.start
        let end = interval.end
        let descriptor = FetchDescriptor<LedgerEntry>(
            predicate: #Predicate<LedgerEntry> { $0.date >= start && $0.date < end }
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Money spent in `entries`, in one category or, with nil, in all of them.
    static func spent(_ entries: [LedgerEntry], in category: SpendCategory?) -> Decimal {
        entries.reduce(Decimal.zero) { total, entry in
            if entry.isIncome { return total }
            if let category, entry.category != category { return total }
            return total + entry.amount
        }
    }
}
