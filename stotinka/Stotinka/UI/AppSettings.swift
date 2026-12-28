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
        static let notify = "settings.notifyOnAutoLog"
    }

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

    @Published var notifyOnAutoLog: Bool {
        didSet { defaults.set(notifyOnAutoLog, forKey: Keys.notify) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        theme = ThemeChoice(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .system
        language = LanguageChoice(rawValue: defaults.string(forKey: Keys.language) ?? "") ?? .system
        currencyCode = defaults.string(forKey: Keys.currency) ?? "EUR"
        notifyOnAutoLog = defaults.bool(forKey: Keys.notify)
    }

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

    func money(_ amount: Decimal) -> String {
        amount.formatted(.currency(code: currencyCode).locale(locale))
    }
}
