import Foundation

/// Where a category's spending stands against its monthly limit.
enum LimitLevel {
    case ok
    /// 80% of the limit or more is used.
    case near
    /// More than the limit is spent.
    case over
}

enum Limits {
    static func level(spent: Decimal, limit: Decimal) -> LimitLevel {
        guard limit > 0 else { return .ok }
        if spent > limit { return .over }
        return spent * 10 >= limit * 8 ? .near : .ok
    }

    /// Part of the limit that is used, capped to 0...1 for progress bars.
    static func fraction(spent: Decimal, limit: Decimal) -> Double {
        guard limit > 0 else { return 0 }
        let ratio = NSDecimalNumber(decimal: spent / limit).doubleValue
        return min(max(ratio, 0), 1)
    }
}
