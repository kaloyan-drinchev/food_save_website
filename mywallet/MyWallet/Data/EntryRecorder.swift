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

    /// Title and body of the notification confirming a recorded payment. The
    /// body says how the month stands: against the category's limit if it has
    /// one, otherwise the month's total.
    static func notificationText(
        for entry: LedgerEntry,
        settings: AppSettings,
        context: ModelContext
    ) -> (title: String, body: String) {
        let name = entry.merchant.isEmpty ? settings.t(.unknownMerchant) : entry.merchant
        let title = entry.needsReview
            ? settings.t(.notifReviewTitle)
            : "\(settings.money(entry.amount)) · \(name)"

        let month = Spending.entries(in: Spending.monthInterval(containing: entry.date), context: context)
        if !entry.isIncome, let limit = settings.limit(for: entry.category) {
            let spent = Spending.spent(month, in: entry.category)
            let over = Limits.level(spent: spent, limit: limit) == .over
            let body = settings.t(
                over ? .notifOverLimit : .notifLimit,
                settings.t(entry.category.titleKey),
                settings.money(spent),
                settings.money(limit, compact: true)
            )
            return (title, body)
        }
        return (title, settings.t(.notifMonthTotal, settings.money(Spending.spent(month, in: nil))))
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
