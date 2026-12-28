import Charts
import SwiftData
import SwiftUI

struct CategorySlice: Identifiable {
    let category: SpendCategory
    let total: Decimal
    /// Part of the month's spending, 0...1.
    let share: Double

    var id: String { category.rawValue }
}

struct DayTotal: Identifiable {
    let day: Date
    let total: Decimal

    var id: Date { day }
}

/// Totals for the entries of one month.
struct MonthStats {
    var spent: Decimal = 0
    var income: Decimal = 0
    var count = 0
    var reviewCount = 0
    var slices: [CategorySlice] = []
    var days: [DayTotal] = []

    init(entries: [LedgerEntry], calendar: Calendar) {
        var byCategory: [SpendCategory: Decimal] = [:]
        var byDay: [Date: Decimal] = [:]

        for entry in entries {
            count += 1
            if entry.needsReview {
                reviewCount += 1
            }
            if entry.isIncome {
                income += entry.amount
                continue
            }
            spent += entry.amount
            byCategory[entry.category, default: 0] += entry.amount
            byDay[calendar.startOfDay(for: entry.date), default: 0] += entry.amount
        }

        let total = spent
        slices = byCategory
            .map { category, sum in
                CategorySlice(category: category, total: sum, share: total > 0 ? (sum / total).doubleValue : 0)
            }
            .sorted { $0.total > $1.total }
        days = byDay
            .map { DayTotal(day: $0.key, total: $0.value) }
            .sorted { $0.day < $1.day }
    }
}

struct OverviewView: View {
    @EnvironmentObject private var settings: AppSettings
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]

    @State private var month = Date()
    @State private var showingNew = false
    @State private var showingGuide = false

    private let openTransactions: () -> Void

    init(openTransactions: @escaping () -> Void = {}) {
        self.openTransactions = openTransactions
    }

    private var calendar: Calendar { Calendar.current }

    private var interval: DateInterval {
        calendar.dateInterval(of: .month, for: month) ?? DateInterval(start: month, duration: 0)
    }

    private var isCurrentMonth: Bool {
        calendar.isDate(month, equalTo: Date(), toGranularity: .month)
    }

    private var monthTitle: String {
        month.formatted(Date.FormatStyle().month(.wide).year().locale(settings.locale))
    }

    var body: some View {
        let interval = self.interval
        let stats = MonthStats(
            entries: entries.filter { $0.date >= interval.start && $0.date < interval.end },
            calendar: calendar
        )

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if entries.isEmpty {
                        welcomeCard
                    }
                    monthPicker
                    summaryCard(stats)
                    if stats.reviewCount > 0 {
                        reviewBanner(stats.reviewCount)
                    }
                    if stats.slices.isEmpty {
                        Text(settings.t(.nothingThisMonth))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                    } else {
                        categoryCard(stats)
                        dailyCard(stats, interval: interval)
                    }
                }
                .padding(16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(settings.t(.tabOverview))
            .toolbar {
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

    // MARK: Sections

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "wave.3.right.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(Color.accentColor)
            Text(settings.t(.welcomeTitle))
                .font(.title3.weight(.semibold))
            Text(settings.t(.welcomeBody))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                showingGuide = true
            } label: {
                Text(settings.t(.setUpAutomation))
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.top, 4)
        }
        .card()
    }

    private var monthPicker: some View {
        HStack {
            Button {
                shiftMonth(by: -1)
            } label: {
                Image(systemName: "chevron.left")
                    .frame(width: 40, height: 36)
            }
            .accessibilityLabel(settings.t(.previousMonth))

            Spacer()
            Text(monthTitle)
                .font(.headline)
            Spacer()

            Button {
                shiftMonth(by: 1)
            } label: {
                Image(systemName: "chevron.right")
                    .frame(width: 40, height: 36)
            }
            .disabled(isCurrentMonth)
            .accessibilityLabel(settings.t(.nextMonth))
        }
    }

    private func summaryCard(_ stats: MonthStats) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(settings.t(.spent))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(settings.money(stats.spent))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Divider()
            HStack(alignment: .top, spacing: 12) {
                miniStat(settings.t(.dailyAverage), settings.money(dailyAverage(of: stats.spent)))
                miniStat(settings.t(.incomeLabel), settings.money(stats.income))
                miniStat(settings.t(.transactionsCount), String(stats.count))
            }
        }
        .card()
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reviewBanner(_ count: Int) -> some View {
        Button(action: openTransactions) {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.orange)
                Text(settings.t(.reviewBanner, String(count)))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    private func categoryCard(_ stats: MonthStats) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(settings.t(.byCategory))
                .font(.headline)

            ZStack {
                Chart(stats.slices) { slice in
                    SectorMark(
                        angle: .value("Amount", slice.total.doubleValue),
                        innerRadius: .ratio(0.64),
                        angularInset: 1.5
                    )
                    .cornerRadius(5)
                    .foregroundStyle(slice.category.color)
                }
                .chartLegend(.hidden)
                .frame(height: 210)

                if let top = stats.slices.first {
                    VStack(spacing: 2) {
                        Image(systemName: top.category.symbol)
                            .font(.title3)
                            .foregroundStyle(top.category.color)
                        Text(settings.t(top.category.titleKey))
                            .font(.footnote.weight(.semibold))
                        Text(percent(top.share))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            ForEach(stats.slices) { slice in
                HStack(spacing: 12) {
                    CategoryBadge(category: slice.category, size: 34)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(settings.t(slice.category.titleKey))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text(settings.money(slice.total))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                        }
                        ProgressView(value: slice.share)
                            .tint(slice.category.color)
                    }
                }
            }
        }
        .card()
    }

    private func dailyCard(_ stats: MonthStats, interval: DateInterval) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(settings.t(.dailySpending))
                .font(.headline)

            Chart(stats.days) { day in
                BarMark(
                    x: .value("Day", day.day, unit: .day),
                    y: .value("Amount", day.total.doubleValue)
                )
                .cornerRadius(3)
                .foregroundStyle(Color.accentColor)
            }
            .chartXScale(domain: interval.start...interval.end)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: Date.FormatStyle().day())
                }
            }
            .frame(height: 170)
        }
        .card()
    }

    // MARK: Helpers

    private func shiftMonth(by delta: Int) {
        guard let moved = calendar.date(byAdding: .month, value: delta, to: month) else { return }
        withAnimation(.snappy) {
            month = min(moved, Date())
        }
    }

    /// Spending per day: over the days elapsed so far in the current month,
    /// over the whole month for past months.
    private func dailyAverage(of spent: Decimal) -> Decimal {
        let days: Int
        if isCurrentMonth {
            days = calendar.component(.day, from: Date())
        } else {
            days = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        }
        return days > 0 ? spent / Decimal(days) : 0
    }

    private func percent(_ share: Double) -> String {
        share.formatted(.percent.precision(.fractionLength(0)).locale(settings.locale))
    }
}
