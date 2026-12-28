import SwiftUI

enum ThemeChoice: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    /// nil follows the iPhone's own light/dark setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var titleKey: L {
        switch self {
        case .system: return .themeSystem
        case .light: return .themeLight
        case .dark: return .themeDark
        }
    }
}

enum LanguageChoice: String, CaseIterable, Identifiable {
    case system
    case en
    case bg

    var id: String { rawValue }
}

/// The user's preferences, kept in UserDefaults. Also the place views ask for
/// translated text and formatted money.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    static let currencies = ["EUR", "USD", "GBP", "CHF", "RON", "TRY", "RSD", "MKD", "PLN", "CZK", "HUF", "BGN"]

    private enum Keys {
        static let theme = "settings.theme"
        static let language = "settings.language"
        static let currency = "settings.currency"
        static let notifications = "settings.notifications"
        static let askedNotifications = "settings.askedNotifications"
        static let limits = "settings.limits"
        static let setupDone = "settings.setupDone"
    }

    private static let posix = Locale(identifier: "en_US_POSIX")

    private let defaults: UserDefaults

    @Published var theme: ThemeChoice {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }

    @Published var language: LanguageChoice {
        didSet { defaults.set(language.rawValue, forKey: Keys.language) }
    }

    @Published var currencyCode: String {
        didSet { defaults.set(currencyCode, forKey: Keys.currency) }
    }

    /// Whether a notification is posted for each recorded payment.
    @Published var notifications: Bool {
        didSet { defaults.set(notifications, forKey: Keys.notifications) }
    }

    /// True once the Apple Pay guide was opened or a payment arrived, which
    /// retires the setup button on the home screen.
    @Published var setupDone: Bool {
        didSet { defaults.set(setupDone, forKey: Keys.setupDone) }
    }

    /// Monthly limits by category raw value. Categories without one are absent.
    @Published private(set) var limits: [String: Decimal]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        theme = ThemeChoice(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .system
        language = LanguageChoice(rawValue: defaults.string(forKey: Keys.language) ?? "") ?? .system
        currencyCode = defaults.string(forKey: Keys.currency) ?? "EUR"
        notifications = defaults.bool(forKey: Keys.notifications)
        setupDone = defaults.bool(forKey: Keys.setupDone)
        let stored = defaults.dictionary(forKey: Keys.limits) as? [String: String] ?? [:]
        limits = stored.compactMapValues { Decimal(string: $0, locale: AppSettings.posix) }
    }

    // MARK: Limits

    func limit(for category: SpendCategory) -> Decimal? {
        limits[category.rawValue]
    }

    /// Sets the monthly limit; nil or zero removes it.
    func setLimit(_ amount: Decimal?, for category: SpendCategory) {
        if let amount, amount > 0 {
            limits[category.rawValue] = amount
        } else {
            limits.removeValue(forKey: category.rawValue)
        }
        defaults.set(limits.mapValues { NSDecimalNumber(decimal: $0).stringValue }, forKey: Keys.limits)
    }

    #if DEBUG
    /// Limits for the demo month: applied to this run only, never saved.
    func applyDemoLimits(_ demo: [SpendCategory: Decimal]) {
        limits = Dictionary(uniqueKeysWithValues: demo.map { ($0.key.rawValue, $0.value) })
    }
    #endif

    // MARK: Notifications

    /// Shows the system permission prompt the first time the app is opened.
    @MainActor
    func askForNotificationsOnce() async {
        guard !defaults.bool(forKey: Keys.askedNotifications) else { return }
        defaults.set(true, forKey: Keys.askedNotifications)
        notifications = await Notifier.requestAuthorization()
    }

    // MARK: Language and formatting

    /// The language the interface is shown in right now.
    var lang: Lang {
        switch language {
        case .en: return .en
        case .bg: return .bg
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.hasPrefix("bg") ? .bg : .en
        }
    }

    /// Locale for dates and numbers, matching the interface language.
    var locale: Locale {
        let current = Locale.current
        if current.language.languageCode?.identifier == lang.rawValue {
            return current
        }
        return Locale(identifier: lang == .bg ? "bg_BG" : "en_GB")
    }

    func t(_ key: L, _ args: String...) -> String {
        key.text(lang, args)
    }

    /// "12,34 €". With `compact`, whole amounts drop the decimals: "400 €".
    func money(_ amount: Decimal, compact: Bool = false) -> String {
        let style = Decimal.FormatStyle.Currency(code: currencyCode, locale: locale)
        if compact && amount.isWhole {
            return amount.formatted(style.precision(.fractionLength(0)))
        }
        return amount.formatted(style)
    }

    /// "12,5" rather than "12,50 €": plain text the user can keep typing into.
    func plainNumber(_ amount: Decimal) -> String {
        amount.formatted(
            .number
                .grouping(.never)
                .precision(.fractionLength(0...2))
                .locale(locale)
        )
    }
}

extension Decimal {
    var isWhole: Bool {
        var value = self
        var rounded = Decimal()
        NSDecimalRound(&rounded, &value, 0, .plain)
        return rounded == self
    }

    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}
