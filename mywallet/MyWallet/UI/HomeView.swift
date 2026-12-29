import SwiftData
import SwiftUI

/// One category's line on the home screen.
struct CategoryRow: Identifiable {
    let category: SpendCategory
    let spent: Decimal
    /// Part of the month's spending, 0...1.
    let share: Double
    let limit: Decimal?

    var id: String { category.rawValue }

    var level: LimitLevel {
        limit.map { Limits.level(spent: spent, limit: $0) } ?? .ok
    }
}

/// Totals for the entries of one month.
struct MonthStats {
    var spent: Decimal = 0
    var reviewCount = 0
    var rows: [CategoryRow] = []

    init(entries: [LedgerEntry], limits: [String: Decimal]) {
        var byCategory: [SpendCategory: Decimal] = [:]
        for entry in entries {
            if entry.needsReview {
                reviewCount += 1
            }
            if entry.isIncome {
                continue
            }
            spent += entry.amount
            byCategory[entry.category, default: 0] += entry.amount
        }
        // A category with a limit is listed even before anything is spent in it.
        for key in limits.keys {
            if let category = SpendCategory(rawValue: key), byCategory[category] == nil {
                byCategory[category] = 0
            }
        }

        let total = spent
        rows = byCategory
            .map { category, sum in
                CategoryRow(
                    category: category,
                    spent: sum,
                    share: total > 0 ? (sum / total).doubleValue : 0,
                    limit: limits[category.rawValue]
                )
            }
            .sorted { first, second in
                first.spent != second.spent
                    ? first.spent > second.spent
                    : first.category.rawValue < second.category.rawValue
            }
    }
}

/// True when a debug launch argument asks for this sheet to be open at start.
private func launchesWith(sheet: String) -> Bool {
    #if DEBUG
    return DebugLaunch.sheet == sheet
    #else
    return false
    #endif
}

/// The home screen: what was spent this month, and where.
struct HomeView: View {
    @EnvironmentObject private var settings: AppSettings

    @State private var month = Date()
    @State private var showingNew = launchesWith(sheet: "editor")
    @State private var showingGuide = launchesWith(sheet: "guide")

    private let openTransactions: () -> Void

    init(openTransactions: @escaping () -> Void = {}) {
        self.openTransactions = openTransactions
    }

    private var calendar: Calendar { Calendar.current }

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: Date(), toGranularity: .month)
    }

    private var monthTitle: String {
        month.formatted(Date.FormatStyle().month(.wide).year().locale(settings.locale))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                MonthView(
                    interval: Spending.monthInterval(containing: month, calendar: calendar),
                    showsSetup: !settings.setupDone,
                    onSetup: { showingGuide = true },
                    onReview: openTransactions
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color.appBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    BrandMark()
                }
                ToolbarItem(placement: .principal) {
                    monthPicker
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNew = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(settings.t(.addTransaction))
                }
            }
            .sheet(isPresented: $showingNew) {
                EntryEditorView(entry: nil)
            }
            .sheet(isPresented: $showingGuide) {
                NavigationStack {
                    AutomationGuideView(showsCloseButton: true)
                }
            }
        }
    }

    private var monthPicker: some View {
        HStack(spacing: 4) {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 36, height: 32)
            }
            .accessibilityLabel(settings.t(.previousMonth))

            Text(monthTitle)
                .font(.headline)
                .lineLimit(1)
                .frame(minWidth: 150)

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 36, height: 32)
            }
            .disabled(isCurrentMonth)
            .accessibilityLabel(settings.t(.nextMonth))
        }
    }

    private func shiftMonth(by delta: Int) {
        guard let moved = calendar.date(byAdding: .month, value: delta, to: month) else { return }
        month = min(moved, Date())
    }
}

/// The content for one month. A separate view so the database is asked only
/// for that month's entries.
private struct MonthView: View {
    @EnvironmentObject private var settings: AppSettings
    @Query private var entries: [LedgerEntry]
    @State private var limitCategory: SpendCategory? = launchesWith(sheet: "limit") ? .groceries : nil

    private let showsSetup: Bool
    private let onSetup: () -> Void
    private let onReview: () -> Void

    init(
        interval: DateInterval,
        showsSetup: Bool,
        onSetup: @escaping () -> Void,
        onReview: @escaping () -> Void
    ) {
        let start = interval.start
        let end = interval.end
        _entries = Query(
            filter: #Predicate<LedgerEntry> { $0.date >= start && $0.date < end },
            sort: \LedgerEntry.date,
            order: .reverse
        )
        self.showsSetup = showsSetup
        self.onSetup = onSetup
        self.onReview = onReview
    }

    var body: some View {
        let stats = MonthStats(entries: entries, limits: settings.limits)

        VStack(spacing: 16) {
            VStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text(settings.t(.spent))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(settings.money(stats.spent))
                        .font(.system(size: 60, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
                .accessibilityElement(children: .combine)

                if stats.spent > 0 {
                    ShareBar(rows: stats.rows)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 20)
            .padding(.bottom, 8)

            if showsSetup {
                Button(action: onSetup) {
                    Label(settings.t(.setUpApplePay), systemImage: "wave.3.right")
                }
                .buttonStyle(PrimaryButtonStyle())
            }

            if stats.reviewCount > 0 {
                Button(action: onReview) {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundStyle(Color.gold)
                        Text(settings.t(.reviewBanner, String(stats.reviewCount)))
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .card()
                }
                .buttonStyle(.plain)
            }

            if !stats.rows.isEmpty {
                VStack(spacing: 0) {
                    ForEach(stats.rows) { row in
                        Button {
                            limitCategory = row.category
                        } label: {
                            CategoryLine(row: row)
                        }
                        .buttonStyle(.plain)

                        if row.id != stats.rows.last?.id {
                            Divider()
                                .padding(.leading, 48)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
                .background(Color.appSurface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
        .sheet(item: $limitCategory) { category in
            LimitEditorView(category: category)
        }
    }
}

/// A thin bar split by category, showing where the month's money went.
private struct ShareBar: View {
    let rows: [CategoryRow]

    var body: some View {
        let visible = rows.filter { $0.share > 0 }
        GeometryReader { geometry in
            let gaps = CGFloat(max(visible.count - 1, 0)) * 2
            let width = max(geometry.size.width - gaps, 0)
            HStack(spacing: 2) {
                ForEach(visible) { row in
                    Rectangle()
                        .fill(row.category.color)
                        .frame(width: max(width * row.share, 3))
                }
            }
        }
        .frame(height: 10)
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }
}

/// Category, amount spent and, if a limit is set, progress towards it.
private struct CategoryLine: View {
    @EnvironmentObject private var settings: AppSettings
    let row: CategoryRow

    /// The bar's colour says only how close the limit is, never the category.
    private var barColor: Color {
        switch row.level {
        case .ok: return .accentColor
        case .near: return .gold
        case .over: return .red
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: row.category, size: 36)

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(settings.t(row.category.titleKey))
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(settings.money(row.spent))
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(row.level == .over ? Color.red : Color.primary)
                        .lineLimit(1)
                    if let limit = row.limit {
                        Text("/ " + settings.money(limit, compact: true))
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                if let limit = row.limit {
                    ProgressView(value: Limits.fraction(spent: row.spent, limit: limit))
                        .tint(barColor)
                }
            }
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }
}
