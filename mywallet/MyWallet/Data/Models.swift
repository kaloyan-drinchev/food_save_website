import Foundation
import SwiftData

/// How an entry got into the app.
enum EntrySource: String {
    case manual
    case applePay
}

/// One expense or income.
@Model
final class LedgerEntry {
    var id: UUID = UUID()
    /// Always positive; `isIncome` gives the direction.
    var amount: Decimal = Decimal.zero
    var isIncome: Bool = false
    var merchant: String = ""
    var categoryRaw: String = "other"
    var card: String = ""
    var note: String = ""
    var date: Date = Date()
    var sourceRaw: String = "manual"
    /// Set when Apple Pay reported the payment without an amount or merchant.
    var needsReview: Bool = false

    init(
        amount: Decimal,
        isIncome: Bool = false,
        merchant: String = "",
        category: SpendCategory = .other,
        card: String = "",
        note: String = "",
        date: Date = Date(),
        source: EntrySource = .manual,
        needsReview: Bool = false
    ) {
        self.id = UUID()
        self.amount = amount
        self.isIncome = isIncome
        self.merchant = merchant
        self.categoryRaw = category.rawValue
        self.card = card
        self.note = note
        self.date = date
        self.sourceRaw = source.rawValue
        self.needsReview = needsReview
    }

    var category: SpendCategory {
        get { SpendCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var source: EntrySource {
        EntrySource(rawValue: sourceRaw) ?? .manual
    }
}

/// The category the user picked for a merchant, reused for later payments there.
@Model
final class MerchantRule {
    var merchantKey: String = ""
    var categoryRaw: String = "other"
    var updatedAt: Date = Date()

    init(merchantKey: String, categoryRaw: String) {
        self.merchantKey = merchantKey
        self.categoryRaw = categoryRaw
        self.updatedAt = Date()
    }
}
