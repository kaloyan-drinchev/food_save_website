import Foundation
import SwiftData

/// Creates entries from what Apple Pay reports, and remembers which category
/// the user prefers for each merchant.
enum EntryRecorder {
    /// Saves a card payment. Never refuses: a payment that arrives without an
    /// amount or merchant is still saved, flagged for review, so it is not lost.
    @discardableResult
    static func recordCardPayment(
        amountText: String?,
        merchant: String?,
        card: String?,
        date: Date = Date(),
        settings: AppSettings,
        context: ModelContext
    ) throws -> LedgerEntry {
        let cleanMerchant = (merchant ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCard = (card ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let parsed = AmountParser.parse(amountText ?? "")
        let signed = parsed?.value ?? 0
        // A negative amount is money coming back, e.g. a refund.
        let isIncome = signed < 0

        var note = ""
        if let code = parsed?.currencyCode, code != settings.currencyCode {
            note = settings.t(.noteOriginalCurrency, code)
        }

        let entry = LedgerEntry(
            amount: signed.magnitude,
            isIncome: isIncome,
            merchant: cleanMerchant,
            category: isIncome ? .income : category(forMerchant: cleanMerchant, context: context),
            card: cleanCard,
            note: note,
            date: date,
            source: .applePay,
            needsReview: signed == 0 || cleanMerchant.isEmpty
        )
        context.insert(entry)
        try context.save()
        return entry
    }

    /// The user's own choice for this merchant if there is one, otherwise a
    /// guess from the merchant name.
    static func category(forMerchant merchant: String, context: ModelContext) -> SpendCategory {
        if let rule = rule(forMerchant: merchant, context: context),
           let remembered = SpendCategory(rawValue: rule.categoryRaw) {
            return remembered
        }
        return Categorizer.suggest(merchant: merchant) ?? .other
    }

    /// Remembers that payments at `merchant` belong in `category`.
    static func learn(merchant: String, category: SpendCategory, context: ModelContext) {
        let key = Categorizer.ruleKey(merchant)
        guard !key.isEmpty, category != .income else { return }
        if let existing = rule(forMerchant: merchant, context: context) {
            existing.categoryRaw = category.rawValue
            existing.updatedAt = Date()
        } else {
            context.insert(MerchantRule(merchantKey: key, categoryRaw: category.rawValue))
        }
    }

    private static func rule(forMerchant merchant: String, context: ModelContext) -> MerchantRule? {
        let key = Categorizer.ruleKey(merchant)
        guard !key.isEmpty else { return nil }
        var descriptor = FetchDescriptor<MerchantRule>(
            predicate: #Predicate<MerchantRule> { $0.merchantKey == key }
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }
}
