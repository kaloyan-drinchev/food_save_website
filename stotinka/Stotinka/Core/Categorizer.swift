import Foundation

/// Guesses a category from the merchant name that Apple Pay reports.
enum Categorizer {
    /// Keywords are lowercase. Short ones (four letters or fewer) must match a
    /// whole word so that "eko" does not match "Ekont"; longer ones may appear
    /// anywhere, so "kaufland" matches "KAUFLAND BULGARIA 1234".
    private static let keywords: [(category: SpendCategory, words: [String])] = [
        (.groceries, [
            "lidl", "kaufland", "billa", "fantastico", "фантастико", "t market", "t-market",
            "cba", "metro cash", "bulmag", "булмаг", "345", "hit", "carrefour", "aldi", "tesco",
            "spar", "supermarket", "супермаркет", "hipermarket", "хипермаркет", "magazin", "магазин",
            "grocery", "bakery", "пекарна", "plod", "zelenchuk", "ebag", "glovo market", "лидл",
            "кауфланд", "билла", "rewe", "penny", "mercadona", "edeka",
        ]),
        (.fuel, [
            "omv", "shell", "lukoil", "лукойл", "eko", "petrol", "петрол", "rompetrol", "gazprom",
            "benzinostan", "бензиностан", "bp", "circle k", "dieselor", "aral", "esso", "moil",
        ]),
        (.dining, [
            "mcdonald", "kfc", "burger", "subway", "happy bar", "restaurant", "ресторант", "restorant",
            "pizza", "пица", "domino", "starbucks", "costa", "cafe", "caffe", "coffee", "кафе",
            "bistro", "бистро", "takeaway", "foodpanda", "glovo", "wolt", "sushi", "суши", "grill",
            "дюнер", "doner", "kebab", "bar", "pub", "механа", "mehana", "sladkar", "сладкар",
            "nedelya", "неделя", "social cafe", "raffy", "фурна",
        ]),
        (.transport, [
            "uber", "bolt", "taxi", "такси", "yellow", "bdz", "бдж", "sofia traffic", "urban mobility",
            "градска мобилност", "цгм", "parking", "паркинг", "sofiyski avto", "union ivkoni",
            "flixbus", "metropolitan", "метрополитен", "vinetk", "винетк", "bgtoll", "toll", "spark",
        ]),
        (.travel, [
            "ryanair", "wizz", "bulgaria air", "lufthansa", "booking", "airbnb", "hotel", "хотел",
            "hostel", "airport", "летище", "expedia", "tripadvisor", "rent a car", "rentacar",
        ]),
        (.shopping, [
            "zara", "h&m", "decathlon", "emag", "technopolis", "технополис", "technomarket",
            "техномаркет", "zora", "amazon", "aliexpress", "temu", "shein", "lc waikiki", "sinsay",
            "pepco", "jysk", "mall", "мол", "about you", "aboutyou", "sport depot", "ozone", "ozon",
            "apple store", "nike", "adidas", "reserved", "bershka", "pull&bear", "new yorker",
            "ccc", "deichmann", "douglas", "notino", "action", "kik", "humana", "книжарница",
            "ciela", "сиела", "helikon", "хеликон",
        ]),
        (.home, [
            "ikea", "praktiker", "практикер", "mr bricolage", "bricolage", "бриколаж", "praktis",
            "практис", "bauhaus", "leroy", "hornbach", "aiko", "айко", "videnov", "виденов", "mebel",
            "мебел", "home max", "homemax", "naem", "наем", "rent",
        ]),
        (.bills, [
            "a1", "vivacom", "виваком", "yettel", "йеттел", "evn", "cez", "чез", "electrohold",
            "електрохолд", "energo", "енерго", "toplofik", "топлофик", "sofiyska voda",
            "софийска вода", "vik", "вик", "overgas", "овергаз", "bulsatcom", "булсатком",
            "epay", "easypay", "изипей", "insurance", "застрах", "zastrah", "данък", "danak",
            "netflix", "spotify", "youtube", "hbo", "disney", "icloud", "apple.com/bill",
            "google one", "microsoft", "adobe", "chatgpt", "openai", "anthropic", "claude",
        ]),
        (.health, [
            "apteka", "аптека", "pharmacy", "sopharmacy", "subra", "субра", "remedium", "ремедиум",
            "medical", "медицин", "dental", "дентал", "stomatolog", "стоматолог", "clinic", "клиника",
            "bolnitsa", "болница", "hospital", "lab", "лаборатория", "optic", "оптик", "dm", "lilly",
            "лили", "fitness", "фитнес", "gym", "pulse", "next level", "multisport", "мултиспорт",
        ]),
        (.entertainment, [
            "cinema", "кино", "arena", "theatre", "theater", "театър", "teatar", "concert", "концерт",
            "eventim", "ticket", "билет", "steam", "playstation", "xbox", "nintendo", "epic games",
            "museum", "музей", "bowling", "боулинг", "escape", "zoo", "зоопарк", "bookstore",
        ]),
    ]

    /// Lowercased name with punctuation collapsed to single spaces.
    static func normalise(_ merchant: String) -> String {
        tokens(of: merchant).joined(separator: " ")
    }

    /// Key used to remember the user's own choice for a merchant. Numbers are
    /// dropped so "LIDL 204" and "LIDL 318" share one rule.
    static func ruleKey(_ merchant: String) -> String {
        tokens(of: merchant)
            .filter { token in !token.allSatisfy(\.isNumber) }
            .joined(separator: " ")
    }

    static func suggest(merchant: String) -> SpendCategory? {
        let words = tokens(of: merchant)
        guard !words.isEmpty else { return nil }
        let wordSet = Set(words)
        // Padding lets phrase keywords match on word boundaries.
        let padded = " " + words.joined(separator: " ") + " "
        let lowered = merchant.lowercased()

        for (category, candidates) in keywords {
            for keyword in candidates {
                let hit: Bool
                if keyword.contains(where: { !$0.isLetter && !$0.isNumber && $0 != " " }) {
                    // Keywords with punctuation ("h&m", "apple.com/bill") are
                    // compared against the raw text.
                    hit = lowered.contains(keyword)
                } else if keyword.count <= 4 {
                    hit = wordSet.contains(keyword)
                } else if keyword.contains(" ") {
                    hit = padded.contains(" " + keyword)
                } else {
                    hit = words.contains { $0.contains(keyword) }
                }
                if hit { return category }
            }
        }
        return nil
    }

    private static func tokens(of text: String) -> [String] {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }
}
