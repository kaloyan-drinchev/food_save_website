import Foundation

/// Languages the interface is written in.
enum Lang: String, CaseIterable {
    case en
    case bg
}

/// Every piece of interface text, in both languages.
///
/// The texts live in code instead of a string catalog so the language can be
/// switched from inside the app at any moment, and so the compiler refuses to
/// build if a text is missing a translation.
enum L: CaseIterable {
    // Tabs
    case tabHome, tabTransactions, tabSettings
    // Categories
    case catGroceries, catDining, catTransport, catFuel, catShopping, catBills
    case catHealth, catEntertainment, catTravel, catHome, catIncome, catOther
    // Common
    case cancel, save, delete, ok, addTransaction
    // Home
    case spent, reviewBanner, previousMonth, nextMonth, setUpApplePay
    // Limits
    case monthlyLimit, monthlyLimits, removeLimit
    // Transactions
    case searchPrompt, today, yesterday, emptyTitle, noResultsTitle, needsReview, unknownMerchant
    // Editor
    case newTransaction, editTransaction, expense, income, merchant, date, card, note
    case deleteTransaction
    // Settings
    case theme, themeSystem, themeLight, themeDark, language, languageSystem, currency
    case notifications, notifyDeniedTitle, notifyDeniedBody, exportCSV
    // Apple Pay guide
    case openShortcuts
    case step1Title, step1Body, step2Title, step2Body, step3Title, step3Body
    case step4Title, step4Body, step5Title, step5Body
    // Automatic recording
    case noteOriginalCurrency, notifReviewTitle, notifMonthTotal, notifLimit, notifOverLimit

    /// The text in the given language. `{0}`, `{1}` are replaced by `args`.
    func text(_ lang: Lang, _ args: [String] = []) -> String {
        let pair = self.pair
        var result = lang == .bg ? pair.bg : pair.en
        for (index, value) in args.enumerated() {
            result = result.replacingOccurrences(of: "{\(index)}", with: value)
        }
        return result
    }

    private var pair: (en: String, bg: String) {
        switch self {
        case .tabHome: return ("Home", "Начало")
        case .tabTransactions: return ("Transactions", "Транзакции")
        case .tabSettings: return ("Settings", "Настройки")

        case .catGroceries: return ("Groceries", "Храна")
        case .catDining: return ("Eating out", "Заведения")
        case .catTransport: return ("Transport", "Транспорт")
        case .catFuel: return ("Fuel", "Гориво")
        case .catShopping: return ("Shopping", "Покупки")
        case .catBills: return ("Bills", "Сметки")
        case .catHealth: return ("Health", "Здраве")
        case .catEntertainment: return ("Fun", "Забавления")
        case .catTravel: return ("Travel", "Пътувания")
        case .catHome: return ("Home", "Дом")
        case .catIncome: return ("Income", "Приход")
        case .catOther: return ("Other", "Други")

        case .cancel: return ("Cancel", "Отказ")
        case .save: return ("Save", "Запази")
        case .delete: return ("Delete", "Изтрий")
        case .ok: return ("OK", "Добре")
        case .addTransaction: return ("Add transaction", "Добави транзакция")

        case .spent: return ("Spent", "Похарчени")
        case .reviewBanner: return ("{0} to review", "{0} за преглед")
        case .previousMonth: return ("Previous month", "Предишен месец")
        case .nextMonth: return ("Next month", "Следващ месец")
        case .setUpApplePay: return ("Set up Apple Pay", "Настрой Apple Pay")

        case .monthlyLimit: return ("Monthly limit", "Месечен лимит")
        case .monthlyLimits: return ("Monthly limits", "Месечни лимити")
        case .removeLimit: return ("Remove limit", "Премахни лимита")

        case .searchPrompt: return ("Search", "Търсене")
        case .today: return ("Today", "Днес")
        case .yesterday: return ("Yesterday", "Вчера")
        case .emptyTitle: return ("No transactions", "Няма транзакции")
        case .noResultsTitle: return ("No results", "Няма резултати")
        case .needsReview: return ("Needs review", "За преглед")
        case .unknownMerchant: return ("Unknown merchant", "Неизвестен търговец")

        case .newTransaction: return ("New transaction", "Нова транзакция")
        case .editTransaction: return ("Edit", "Редакция")
        case .expense: return ("Expense", "Разход")
        case .income: return ("Income", "Приход")
        case .merchant: return ("Merchant", "Търговец")
        case .date: return ("Date", "Дата")
        case .card: return ("Card", "Карта")
        case .note: return ("Note", "Бележка")
        case .deleteTransaction: return ("Delete", "Изтрий")

        case .theme: return ("Theme", "Тема")
        case .themeSystem: return ("Auto", "Авто")
        case .themeLight: return ("Light", "Светла")
        case .themeDark: return ("Dark", "Тъмна")
        case .language: return ("Language", "Език")
        case .languageSystem: return ("Same as iPhone", "Като на телефона")
        case .currency: return ("Currency", "Валута")
        case .notifications: return ("Notifications", "Известия")
        case .notifyDeniedTitle: return ("Notifications are off", "Известията са изключени")
        case .notifyDeniedBody:
            return (
                "Allow them for MyWallet in the iPhone Settings app.",
                "Разреши ги за MyWallet от Настройки на телефона."
            )
        case .exportCSV: return ("Export CSV", "Експорт в CSV")

        case .openShortcuts: return ("Open Shortcuts", "Отвори Shortcuts")
        case .step1Title: return ("New automation", "Нова автоматизация")
        case .step1Body: return ("Shortcuts → Automation → +", "Shortcuts → Automation → +")
        case .step2Title: return ("Wallet trigger", "Тригер Wallet")
        case .step2Body:
            return (
                "Pick “Wallet” (older iOS: “Transaction”) and tick your cards.",
                "Избери „Wallet“ (в по-стар iOS: „Transaction“) и отбележи картите си."
            )
        case .step3Title: return ("Run Immediately", "Run Immediately")
        case .step3Body:
            return (
                "Turn off “Notify When Run”, then Next.",
                "Изключи „Notify When Run“, после Next."
            )
        case .step4Title: return ("Add the action", "Добави действието")
        case .step4Body:
            return (
                "New Blank Automation → Add Action → MyWallet → “Log Transaction”.",
                "New Blank Automation → Add Action → MyWallet → „Log Transaction“."
            )
        case .step5Title: return ("Fill the fields", "Попълни полетата")
        case .step5Body:
            return (
                "From Shortcut Input: Amount → Amount, Merchant → Merchant, Card → Name. Done.",
                "От Shortcut Input: Amount → Amount, Merchant → Merchant, Card → Name. Done."
            )

        case .noteOriginalCurrency: return ("Paid in {0}", "Платено в {0}")
        case .notifReviewTitle: return ("Check this payment", "Провери това плащане")
        case .notifMonthTotal: return ("This month: {0}", "Този месец: {0}")
        case .notifLimit: return ("{0}: {1} of {2}", "{0}: {1} от {2}")
        case .notifOverLimit: return ("Over the limit. {0}: {1} of {2}", "Над лимита. {0}: {1} от {2}")
        }
    }
}
