import Foundation

/// The fixed set of categories an entry can belong to.
enum SpendCategory: String, CaseIterable, Identifiable, Codable {
    case groceries
    case dining
    case transport
    case fuel
    case shopping
    case bills
    case health
    case entertainment
    case travel
    case home
    case income
    case other

    var id: String { rawValue }

    /// Categories offered when the entry is an expense.
    static let expenseCases: [SpendCategory] = allCases.filter { $0 != .income }

    /// SF Symbol name.
    var symbol: String {
        switch self {
        case .groceries: return "cart.fill"
        case .dining: return "fork.knife"
        case .transport: return "tram.fill"
        case .fuel: return "fuelpump.fill"
        case .shopping: return "bag.fill"
        case .bills: return "bolt.fill"
        case .health: return "cross.case.fill"
        case .entertainment: return "gamecontroller.fill"
        case .travel: return "airplane"
        case .home: return "house.fill"
        case .income: return "arrow.down.circle.fill"
        case .other: return "square.grid.2x2.fill"
        }
    }

    var titleKey: L {
        switch self {
        case .groceries: return .catGroceries
        case .dining: return .catDining
        case .transport: return .catTransport
        case .fuel: return .catFuel
        case .shopping: return .catShopping
        case .bills: return .catBills
        case .health: return .catHealth
        case .entertainment: return .catEntertainment
        case .travel: return .catTravel
        case .home: return .catHome
        case .income: return .catIncome
        case .other: return .catOther
        }
    }
}
