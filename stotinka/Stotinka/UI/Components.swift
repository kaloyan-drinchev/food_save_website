import SwiftUI

extension SpendCategory {
    /// System colours, so each one adapts to the light and dark themes.
    var color: Color {
        switch self {
        case .groceries: return .green
        case .dining: return .orange
        case .transport: return .blue
        case .fuel: return .red
        case .shopping: return .pink
        case .bills: return .yellow
        case .health: return .mint
        case .entertainment: return .purple
        case .travel: return .cyan
        case .home: return .brown
        case .income: return .teal
        case .other: return .gray
        }
    }
}

extension Decimal {
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

/// Rounded tile with the category's symbol.
struct CategoryBadge: View {
    let category: SpendCategory
    var size: CGFloat = 38

    var body: some View {
        Image(systemName: category.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(category.color)
            .frame(width: size, height: size)
            .background(
                category.color.opacity(0.16),
                in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}

/// One line in a list of entries.
struct EntryRow: View {
    @EnvironmentObject private var settings: AppSettings
    let entry: LedgerEntry

    private var title: String {
        entry.merchant.isEmpty ? settings.t(entry.category.titleKey) : entry.merchant
    }

    private var subtitle: String {
        var parts: [String] = []
        if entry.needsReview {
            parts.append(settings.t(.needsReview))
        } else if !entry.merchant.isEmpty {
            parts.append(settings.t(entry.category.titleKey))
        }
        if !entry.card.isEmpty {
            parts.append(entry.card)
        }
        parts.append(entry.date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(settings.locale)))
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: entry.category)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(entry.needsReview ? Color.orange : Color.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text((entry.isIncome ? "+" : "") + settings.money(entry.amount))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(entry.isIncome ? Color.green : Color.primary)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}

private struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color(uiColor: .secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
    }
}

extension View {
    /// Places the view on a rounded panel, like a cell in a grouped list.
    func card() -> some View {
        modifier(CardBackground())
    }
}
