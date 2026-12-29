#if DEBUG
import AppIntents
import Foundation
import SwiftData

/// Sample month for trying the app in the Simulator and for screenshots.
///
/// Launch with the argument `-demoData` (Xcode: Product, Scheme, Edit Scheme,
/// Arguments). The sample lives in memory only and never touches real entries.
/// Compiled into debug builds only.
enum DemoData {
    static var isRequested: Bool {
        ProcessInfo.processInfo.arguments.contains("-demoData")
    }

    private static var seeded = false

    private static let payments: [(merchant: String, amount: String, daysAgo: Int)] = [
        ("LIDL BULGARIA 204", "42,80 €", 0),
        ("Happy Bar & Grill", "36,50 €", 0),
        ("OMV 2034 Sofia", "65,00 €", 1),
        ("BOLT.EU/O/2301", "7,40 €", 1),
        ("Costa Coffee", "", 1),
        ("Kaufland Sofia-Mladost", "88,15 €", 2),
        ("NETFLIX.COM", "9,99 €", 3),
        ("Аптека Марешки", "14,30 €", 3),
        ("eMAG.bg", "129,00 €", 4),
        ("BILLA 512", "23,45 €", 5),
        ("Cinema City", "18,00 €", 6),
        ("A1 Bulgaria", "32,90 €", 7),
        ("Starbucks Serdika", "6,20 €", 7),
        ("IKEA Sofia", "74,00 €", 9),
        ("SHELL BULGARIA", "58,60 €", 11),
        ("Fantastico 12", "51,25 €", 12),
        ("Wizz Air", "86,00 €", 14),
        ("H&M Serdika", "45,90 €", 15),
        ("Sofia Traffic", "1,60 €", 16),
        ("LIDL BULGARIA 318", "61,70 €", 18),
    ]

    @MainActor
    static func seedIfRequested() {
        guard isRequested, !seeded else { return }
        seeded = true

        let settings = AppSettings.shared
        let context = Persistence.container.mainContext
        let calendar = Calendar.current
        let now = Date()
        let monthStart = Spending.monthInterval(containing: now, calendar: calendar).start

        for (index, payment) in payments.enumerated() {
            let wanted = calendar.date(byAdding: .day, value: -payment.daysAgo, to: now) ?? now
            // Keep everything inside the current month, whatever today's date is.
            let date = max(wanted, monthStart).addingTimeInterval(TimeInterval(-index * 1_260))
            _ = try? EntryRecorder.recordCardPayment(
                amountText: payment.amount,
                merchant: payment.merchant,
                card: index % 3 == 0 ? "Revolut" : "Visa",
                date: max(date, monthStart),
                settings: settings,
                context: context
            )
        }
        settings.applyDemoLimits([.groceries: 300, .dining: 40, .fuel: 200])
    }

    /// With `-selfCheck`, runs the Shortcuts action once, exactly as a Wallet
    /// automation would, and writes its answer to Documents/selfcheck.txt.
    /// The build workflow reads that file to confirm the action works.
    @MainActor
    static func runSelfCheckIfRequested() async {
        guard ProcessInfo.processInfo.arguments.contains("-selfCheck") else { return }
        let intent = LogTransactionIntent()
        intent.amount = "12,34 €"
        intent.merchant = "LIDL BULGARIA 204"
        intent.card = "Visa"

        var report: String
        do {
            let result = try await intent.perform()
            let answer: String? = result.value
            report = "OK\n" + (answer ?? "")
        } catch {
            report = "FAILED\n\(error)"
        }
        try? report.write(
            to: URL.documentsDirectory.appending(path: "selfcheck.txt"),
            atomically: true,
            encoding: .utf8
        )
    }
}

/// Launch arguments that open a given screen straight away:
/// `-startTab transactions|settings`, `-startSheet editor|guide|limit`.
enum DebugLaunch {
    static var tab: String? { UserDefaults.standard.string(forKey: "startTab") }
    static var sheet: String? { UserDefaults.standard.string(forKey: "startSheet") }
}
#endif
