import SwiftUI

// MARK: Brand colours

/// The app's palette. Each colour is defined in the asset catalog, with a
/// light and a dark variant where the two themes differ.
extension Color {
    /// Page background: near-white in the light theme, dark navy in the dark one.
    static let appBackground = Color("AppBackground")
    /// Panels and list rows sitting on the page background.
    static let appSurface = Color("AppSurface")
    /// Text and symbols drawn on top of the accent colour.
    static let onAccent = Color("OnAccent")
    /// Golden yellow, for things that need attention.
    static let gold = Color("Gold")
    static let navy = Color("Navy")
}

extension SpendCategory {
    var color: Color {
        switch self {
        case .groceries: return .accentColor
        case .dining: return .orange
        case .transport: return .blue
        case .fuel: return .red
        case .shopping: return .pink
        case .bills: return .gold
        case .health: return .mint
        case .entertainment: return .purple
        case .travel: return .cyan
        case .home: return .brown
        case .income: return .teal
        case .other: return .gray
        }
    }
}

// MARK: Building blocks

/// The W logo.
struct BrandMark: View {
    var height: CGFloat = 22

    var body: some View {
        Image("BrandMark")
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .accessibilityHidden(true)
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
                HStack(spacing: 4) {
                    if entry.needsReview {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(Color.gold)
                    }
                    Text(subtitle)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .font(.footnote)
            }

            Spacer(minLength: 8)

            Text((entry.isIncome ? "+" : "") + settings.money(entry.amount))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(entry.isIncome ? Color.accentColor : Color.primary)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }
}

/// The one filled button style: accent background, full width.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.onAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

private struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.appSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

extension View {
    /// Places the view on a rounded panel.
    func card() -> some View {
        modifier(CardBackground())
    }

    /// Gives a List or Form the app's page background instead of the system one.
    func brandBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Color.appBackground)
    }
}
