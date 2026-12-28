import AppIntents
import SwiftData

/// The Shortcuts action that records a payment.
///
/// A Wallet automation in the Shortcuts app runs it after every Apple Pay
/// payment and fills the three fields from "Shortcut Input". It runs in the
/// background without opening the app.
struct LogTransactionIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Transaction"

    static let description: IntentDescription? = IntentDescription(
        "Saves a card payment as an expense in Stotinka. Use it in a Wallet automation and fill Amount, Merchant and Card from Shortcut Input."
    )

    static let openAppWhenRun: Bool = false

    // Text rather than a number: Apple Pay passes the amount formatted for the
    // phone's region ("12,34 €"), and text is never refused by Shortcuts.
    // All three are optional because iOS sometimes delivers a payment with
    // fields missing; asking for them would stall a background automation.
    @Parameter(title: "Amount", description: "The amount paid, for example 12.34")
    var amount: String?

    @Parameter(title: "Merchant")
    var merchant: String?

    @Parameter(title: "Card")
    var card: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$amount) at \(\.$merchant) paid with \(\.$card)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let settings = AppSettings.shared
        let entry = try EntryRecorder.recordCardPayment(
            amountText: amount,
            merchant: merchant,
            card: card,
            settings: settings,
            context: Persistence.container.mainContext
        )

        let name = entry.merchant.isEmpty ? settings.t(.unknownMerchant) : entry.merchant
        let summary = "\(name) · \(settings.money(entry.amount)) · \(settings.t(entry.category.titleKey))"

        if settings.notifyOnAutoLog {
            Notifier.post(
                title: settings.t(entry.needsReview ? .notifReviewTitle : .notifSavedTitle),
                body: summary
            )
        }
        return .result(value: summary)
    }
}
