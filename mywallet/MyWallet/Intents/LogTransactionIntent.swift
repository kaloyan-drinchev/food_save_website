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
        "Saves a card payment as an expense in MyWallet. Use it in a Wallet automation and fill Amount, Merchant and Card from Shortcut Input."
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
        let context = Persistence.container.mainContext
        let entry = try EntryRecorder.recordCardPayment(
            amountText: amount,
            merchant: merchant,
            card: card,
            settings: settings,
            context: context
        )
        if !settings.setupDone {
            settings.setupDone = true
        }

        let text = EntryRecorder.notificationText(for: entry, settings: settings, context: context)
        if settings.notifications {
            Notifier.post(title: text.title, body: text.body)
        }
        return .result(value: "\(text.title)\n\(text.body)")
    }
}
