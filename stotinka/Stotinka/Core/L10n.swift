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
    case tabOverview, tabTransactions, tabSettings
    // Categories
    case catGroceries, catDining, catTransport, catFuel, catShopping, catBills
    case catHealth, catEntertainment, catTravel, catHome, catIncome, catOther
    // Common
    case cancel, save, delete, ok, addTransaction
    // Overview
    case spent, incomeLabel, transactionsCount, dailyAverage, byCategory, dailySpending
    case nothingThisMonth, reviewBanner, previousMonth, nextMonth
    case welcomeTitle, welcomeBody, setUpAutomation
    // Transactions
    case searchPrompt, today, yesterday, emptyTitle, emptyBody, noResultsTitle, noResultsBody
    case needsReview, unknownMerchant
    // Editor
    case newTransaction, editTransaction, expense, income, details, merchant, date, card, note
    case category, deleteTransaction
    // Settings
    case appearance, theme, themeSystem, themeLight, themeDark, language, languageSystem, currency
    case automation, automationGuide, notifyToggle, notifyDeniedTitle, notifyDeniedBody
    case data, exportCSV, eraseAll, eraseConfirmTitle, eraseConfirmBody, eraseConfirmAction
    case about, version, privacyNote
    // Apple Pay guide
    case guideTitle, guideIntro, openShortcuts, goodToKnow
    case step1Title, step1Body, step2Title, step2Body, step3Title, step3Body
    case step4Title, step4Body, step5Title, step5Body, step6Title, step6Body
    case guideNoteApplePayOnly, guideNoteReview, guideNotePrivacy
    // Automatic recording
    case noteOriginalCurrency, notifSavedTitle, notifReviewTitle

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
        case .tabOverview: return ("Overview", "Обзор")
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
        case .incomeLabel: return ("Income", "Приходи")
        case .transactionsCount: return ("Transactions", "Транзакции")
        case .dailyAverage: return ("Per day", "На ден")
        case .byCategory: return ("By category", "По категории")
        case .dailySpending: return ("Day by day", "По дни")
        case .nothingThisMonth: return ("No spending this month", "Няма разходи за този месец")
        case .reviewBanner: return ("{0} to review", "{0} за преглед")
        case .previousMonth: return ("Previous month", "Предишен месец")
        case .nextMonth: return ("Next month", "Следващ месец")
        case .welcomeTitle: return ("Track payments automatically", "Записвай плащанията автоматично")
        case .welcomeBody:
            return (
                "Pay with Apple Pay and the expense shows up here on its own. It takes two minutes to set up.",
                "Плащаш с Apple Pay и разходът се появява тук сам. Настройката отнема две минути."
            )
        case .setUpAutomation: return ("Set up Apple Pay", "Настрой Apple Pay")

        case .searchPrompt: return ("Merchant, category or card", "Търговец, категория или карта")
        case .today: return ("Today", "Днес")
        case .yesterday: return ("Yesterday", "Вчера")
        case .emptyTitle: return ("No transactions yet", "Все още няма транзакции")
        case .emptyBody:
            return (
                "Add one with the + button, or set up Apple Pay in Settings to record them automatically.",
                "Добави с бутона + или настрой Apple Pay от Настройки, за да се записват автоматично."
            )
        case .noResultsTitle: return ("No results", "Няма резултати")
        case .noResultsBody: return ("Nothing matches “{0}”.", "Нищо не отговаря на „{0}“.")
        case .needsReview: return ("Needs review", "За преглед")
        case .unknownMerchant: return ("Unknown merchant", "Неизвестен търговец")

        case .newTransaction: return ("New transaction", "Нова транзакция")
        case .editTransaction: return ("Edit transaction", "Редакция")
        case .expense: return ("Expense", "Разход")
        case .income: return ("Income", "Приход")
        case .details: return ("Details", "Детайли")
        case .merchant: return ("Merchant", "Търговец")
        case .date: return ("Date", "Дата")
        case .card: return ("Card", "Карта")
        case .note: return ("Note", "Бележка")
        case .category: return ("Category", "Категория")
        case .deleteTransaction: return ("Delete transaction", "Изтрий транзакцията")

        case .appearance: return ("Appearance", "Външен вид")
        case .theme: return ("Theme", "Тема")
        case .themeSystem: return ("Auto", "Авто")
        case .themeLight: return ("Light", "Светла")
        case .themeDark: return ("Dark", "Тъмна")
        case .language: return ("Language", "Език")
        case .languageSystem: return ("Same as iPhone", "Като на телефона")
        case .currency: return ("Currency", "Валута")
        case .automation: return ("Automatic tracking", "Автоматично записване")
        case .automationGuide: return ("Apple Pay setup", "Настройка на Apple Pay")
        case .notifyToggle: return ("Notify when a payment is saved", "Известие при записано плащане")
        case .notifyDeniedTitle: return ("Notifications are off", "Известията са изключени")
        case .notifyDeniedBody:
            return (
                "Allow notifications for Stotinka in the iPhone Settings app.",
                "Разреши известията за Stotinka от приложението Настройки на телефона."
            )
        case .data: return ("Data", "Данни")
        case .exportCSV: return ("Export as CSV", "Експорт в CSV")
        case .eraseAll: return ("Erase all transactions", "Изтрий всички транзакции")
        case .eraseConfirmTitle: return ("Erase all transactions?", "Да изтрия ли всички транзакции?")
        case .eraseConfirmBody: return ("This cannot be undone.", "Това не може да бъде отменено.")
        case .eraseConfirmAction: return ("Erase everything", "Изтрий всичко")
        case .about: return ("About", "Информация")
        case .version: return ("Version", "Версия")
        case .privacyNote:
            return (
                "Everything stays on this iPhone. No bank login, no account, no server.",
                "Всичко остава на този телефон. Без вход в банка, без акаунт, без сървър."
            )

        case .guideTitle: return ("Apple Pay setup", "Настройка на Apple Pay")
        case .guideIntro:
            return (
                "Stotinka saves a payment the moment you pay with Apple Pay. You set this up once, in the Shortcuts app.",
                "Stotinka записва плащането в момента, в който платиш с Apple Pay. Настройва се веднъж, в приложението Shortcuts."
            )
        case .openShortcuts: return ("Open Shortcuts", "Отвори Shortcuts")
        case .goodToKnow: return ("Good to know", "Добре е да знаеш")
        case .step1Title: return ("Create an automation", "Създай автоматизация")
        case .step1Body:
            return (
                "In Shortcuts, open the Automation tab and tap + to add a new automation.",
                "В Shortcuts отвори раздел Automation и натисни +, за да добавиш нова автоматизация."
            )
        case .step2Title: return ("Choose the Wallet trigger", "Избери тригера Wallet")
        case .step2Body:
            return (
                "It is called “Wallet” (on older iOS versions, “Transaction”). Tick the cards you pay with and leave every category selected.",
                "Казва се „Wallet“ (в по-старите версии на iOS – „Transaction“). Отбележи картите, с които плащаш, и остави всички категории избрани."
            )
        case .step3Title: return ("Let it run by itself", "Нека се изпълнява сама")
        case .step3Body:
            return (
                "Choose “Run Immediately”, switch off “Notify When Run” and tap Next.",
                "Избери „Run Immediately“, изключи „Notify When Run“ и натисни Next."
            )
        case .step4Title: return ("Add the Stotinka action", "Добави действието на Stotinka")
        case .step4Body:
            return (
                "Tap “New Blank Automation”, then “Add Action”. Search for Stotinka and pick “Log Transaction”.",
                "Натисни „New Blank Automation“, после „Add Action“. Потърси Stotinka и избери „Log Transaction“."
            )
        case .step5Title: return ("Connect the fields", "Свържи полетата")
        case .step5Body:
            return (
                "Tap Amount and choose Shortcut Input, then tap it again and pick Amount. Do the same for Merchant → Merchant and Card → Name. Tap Done.",
                "Натисни Amount и избери Shortcut Input, после го натисни отново и избери Amount. Направи същото за Merchant → Merchant и Card → Name. Натисни Done."
            )
        case .step6Title: return ("Pay as usual", "Плащай както обикновено")
        case .step6Body:
            return (
                "Every Apple Pay payment with those cards is now saved here and sorted into a category.",
                "Всяко плащане с Apple Pay с тези карти вече се записва тук и се разпределя в категория."
            )
        case .guideNoteApplePayOnly:
            return (
                "Only Apple Pay payments are recorded. Payments with the plastic card, bank transfers and cash withdrawals are not, so add those by hand.",
                "Записват се само плащанията с Apple Pay. Плащания с пластиката, банкови преводи и теглене на пари не се хващат – добавяй ги ръчно."
            )
        case .guideNoteReview:
            return (
                "Now and then iOS passes a payment late or without an amount. Those are marked for review so you can fix them.",
                "Понякога iOS подава плащането със закъснение или без сума. Такива записи се отбелязват за преглед, за да ги поправиш."
            )
        case .guideNotePrivacy:
            return (
                "No bank is involved and nothing leaves your iPhone.",
                "Не участва никаква банка и нищо не напуска телефона ти."
            )

        case .noteOriginalCurrency: return ("Paid in {0}", "Платено в {0}")
        case .notifSavedTitle: return ("Payment saved", "Плащането е записано")
        case .notifReviewTitle: return ("Payment saved, please check it", "Плащането е записано, провери го")
        }
    }
}
