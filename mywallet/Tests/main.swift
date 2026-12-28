// Checks for the parts that do not need an iPhone: reading amounts, guessing
// categories and the translations. Run with Tests/run.sh.

import Foundation

var failures = 0

func expect<T: Equatable>(_ actual: T, _ expected: T, _ what: String) {
    if actual != expected {
        failures += 1
        print("FAIL \(what): got \(actual), expected \(expected)")
    }
}

/// The parsed value in a canonical spelling, so "5.20" and "5.2" compare equal.
func amount(_ text: String) -> String {
    AmountParser.parse(text).map { NSDecimalNumber(decimal: $0.value).stringValue } ?? "nil"
}

func currency(_ text: String) -> String {
    AmountParser.parse(text)?.currencyCode ?? "nil"
}

func category(_ merchant: String) -> String {
    Categorizer.suggest(merchant: merchant)?.rawValue ?? "nil"
}

// Amounts as Apple Pay writes them in different regions.
expect(amount("12,34 €"), "12.34", "comma decimal, symbol after")
expect(amount("€12.34"), "12.34", "dot decimal, symbol before")
expect(amount("12.34"), "12.34", "plain number")
expect(amount("12"), "12", "whole number")
expect(amount("0,5"), "0.5", "one decimal")
expect(amount("5,20 лв."), "5.2", "lev with trailing dot")
expect(amount("1 234,56 €"), "1234.56", "space grouping")
expect(amount("1\u{00A0}234,56\u{00A0}€"), "1234.56", "no-break space grouping")
expect(amount("1.234,56 €"), "1234.56", "dot grouping, comma decimal")
expect(amount("$1,234.56"), "1234.56", "comma grouping, dot decimal")
expect(amount("1,234"), "1234", "comma grouping without decimals")
expect(amount("1.234.567"), "1234567", "repeated grouping")
expect(amount("0,234"), "0.234", "three decimals after zero")
expect(amount("BGN 5.20"), "5.2", "code before")
expect(amount("-3,50 €"), "-3.5", "refund")
expect(amount("(3.50)"), "-3.5", "refund in brackets")
expect(amount(""), "nil", "empty")
expect(amount("  "), "nil", "blank")
expect(amount("n/a"), "nil", "no digits")

expect(currency("12,34 €"), "EUR", "euro symbol")
expect(currency("$5"), "USD", "dollar symbol")
expect(currency("5,20 лв."), "BGN", "lev")
expect(currency("CHF 8.00"), "CHF", "ISO code")
expect(currency("12.34"), "nil", "no currency")

// Merchant names as they appear on card statements.
expect(category("LIDL BULGARIA 204 SOFIA"), "groceries", "Lidl")
expect(category("Kaufland Sofia-Mladost"), "groceries", "Kaufland")
expect(category("БИЛЛА 512"), "groceries", "Billa in Cyrillic")
expect(category("OMV 2034"), "fuel", "OMV")
expect(category("SHELL BULGARIA"), "fuel", "Shell")
expect(category("EKO Bulgaria"), "fuel", "EKO")
expect(category("EKONT EXPRESS"), "nil", "Ekont is not EKO")
expect(category("McDonald's Sofia"), "dining", "McDonald's")
expect(category("HAPPY BAR & GRILL"), "dining", "Happy")
expect(category("BOLT.EU/O/2301"), "transport", "Bolt")
expect(category("UBER *TRIP"), "transport", "Uber")
expect(category("H&M Serdika"), "shopping", "H&M")
expect(category("eMAG.bg"), "shopping", "eMAG")
expect(category("IKEA Sofia"), "home", "IKEA")
expect(category("A1 Bulgaria"), "bills", "A1")
expect(category("NETFLIX.COM"), "bills", "Netflix")
expect(category("Аптека Марешки"), "health", "pharmacy in Cyrillic")
expect(category("dm drogerie markt"), "health", "dm")
expect(category("CINEMA CITY"), "entertainment", "cinema")
expect(category("WIZZ AIR"), "travel", "Wizz")
expect(category("Some Unknown Shop"), "nil", "unknown merchant")
expect(category(""), "nil", "empty merchant")

// Monthly limits.
expect(Limits.level(spent: 79, limit: 100) == .ok, true, "under 80% is fine")
expect(Limits.level(spent: 80, limit: 100) == .near, true, "80% is near")
expect(Limits.level(spent: 100, limit: 100) == .near, true, "exactly the limit is not over")
expect(Limits.level(spent: Decimal(string: "100.01")!, limit: 100) == .over, true, "a cent above is over")
expect(Limits.level(spent: 50, limit: 0) == .ok, true, "no limit")
expect(Limits.fraction(spent: 25, limit: 100), 0.25, "quarter used")
expect(Limits.fraction(spent: 300, limit: 100), 1.0, "capped at full")
expect(Limits.fraction(spent: 10, limit: 0), 0.0, "no limit, no progress")

expect(Categorizer.ruleKey("LIDL 204"), Categorizer.ruleKey("Lidl 318"), "rule key ignores shop numbers")
expect(Categorizer.ruleKey("  "), "", "rule key of blank")

// Every text has both languages, and placeholders survive translation.
for key in L.allCases {
    for lang in Lang.allCases where key.text(lang).trimmingCharacters(in: .whitespaces).isEmpty {
        failures += 1
        print("FAIL empty text for \(key) in \(lang)")
    }
    expect(key.text(.en).contains("{0}"), key.text(.bg).contains("{0}"), "placeholder in \(key)")
}
expect(L.noteOriginalCurrency.text(.en, ["USD"]), "Paid in USD", "placeholder is filled")
expect(L.tabSettings.text(.bg), "Настройки", "Bulgarian text")

for item in SpendCategory.allCases where item.symbol.isEmpty {
    failures += 1
    print("FAIL no symbol for \(item)")
}

if failures == 0 {
    print("All logic checks passed.")
} else {
    print("\(failures) check(s) failed.")
    exit(1)
}
