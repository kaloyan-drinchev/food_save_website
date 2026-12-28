import Foundation

/// Result of reading an amount such as "12,34 €", "$1,234.56" or "BGN 5.20".
struct ParsedAmount: Equatable {
    /// Signed value. Negative means the text carried a minus sign (a refund).
    var value: Decimal
    /// ISO 4217 code if the text named a currency, otherwise nil.
    var currencyCode: String?
}

/// Reads money amounts written in any of the usual European or US notations.
///
/// Apple Pay hands the amount to Shortcuts as text formatted for the phone's
/// region, so the separator and the position of the currency symbol vary.
enum AmountParser {
    private static let symbols: [(token: String, code: String)] = [
        ("€", "EUR"), ("$", "USD"), ("£", "GBP"), ("лв", "BGN"), ("₺", "TRY"),
        ("zł", "PLN"), ("kč", "CZK"), ("lei", "RON"), ("₴", "UAH"), ("ft", "HUF"),
        ("дин", "RSD"), ("ден", "MKD"), ("₽", "RUB"), ("¥", "JPY"),
    ]

    private static let knownCodes: Set<String> = [
        "EUR", "USD", "GBP", "BGN", "TRY", "PLN", "CZK", "RON", "UAH", "HUF",
        "RSD", "MKD", "CHF", "SEK", "NOK", "DKK", "JPY", "CAD", "AUD", "AED",
        "ALL", "BAM", "GEL", "ISK", "MDL", "RUB", "CNY", "INR", "THB", "EGP",
    ]

    static func parse(_ raw: String) -> ParsedAmount? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let firstDigit = text.firstIndex(where: \.isAsciiDigit),
              let lastDigit = text.lastIndex(where: \.isAsciiDigit)
        else { return nil }

        // Only digits and separators between the first and last digit matter;
        // this drops spaces used for grouping and the dot in "лв.".
        let numeric = String(text[firstDigit...lastDigit].filter { $0.isAsciiDigit || $0 == "," || $0 == "." })
        guard let magnitude = Decimal(string: normalise(numeric), locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }

        let prefix = text[..<firstDigit]
        let negative = prefix.contains("-") || prefix.contains("−") || (prefix.contains("(") && text.hasSuffix(")"))
        return ParsedAmount(value: negative ? -magnitude : magnitude, currencyCode: currency(in: text))
    }

    /// Turns "1.234,56" / "1,234.56" / "1234,5" into "1234.56"-style text.
    private static func normalise(_ numeric: String) -> String {
        let commas = numeric.filter { $0 == "," }.count
        let dots = numeric.filter { $0 == "." }.count

        if commas > 0 && dots > 0 {
            // Both present: whichever comes last is the decimal separator.
            let decimal: Character = numeric.lastIndex(of: ",")! > numeric.lastIndex(of: ".")! ? "," : "."
            return replaceDecimal(numeric, decimal: decimal)
        }

        guard commas + dots > 0 else { return numeric }
        let separator: Character = commas > 0 ? "," : "."

        // The same separator more than once can only be grouping: 1.234.567
        if commas + dots > 1 {
            return numeric.filter(\.isAsciiDigit)
        }

        let parts = numeric.split(separator: separator, omittingEmptySubsequences: false)
        let whole = parts.first.map(String.init) ?? ""
        let fraction = parts.count > 1 ? String(parts[1]) : ""
        // "1,234" is one thousand two hundred, but "0,234" and "12,34" are decimals.
        let looksGrouped = fraction.count == 3 && (1...3).contains(whole.count) && whole != "0"
        return looksGrouped ? whole + fraction : replaceDecimal(numeric, decimal: separator)
    }

    private static func replaceDecimal(_ numeric: String, decimal: Character) -> String {
        var result = ""
        for character in numeric {
            if character == decimal {
                result.append(".")
            } else if character.isAsciiDigit {
                result.append(character)
            }
        }
        return result
    }

    private static func currency(in text: String) -> String? {
        let lowered = text.lowercased()
        for (token, code) in symbols where lowered.contains(token) {
            return code
        }
        let words = text.uppercased().components(separatedBy: CharacterSet.letters.inverted)
        return words.first { knownCodes.contains($0) }
    }
}

private extension Character {
    var isAsciiDigit: Bool { isASCII && isNumber }
}
