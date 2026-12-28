import SwiftData
import SwiftUI

/// The entries of one calendar day.
private struct DaySection: Identifiable {
    let day: Date
    let entries: [LedgerEntry]

    var id: Date { day }

    /// Money spent that day; income is not counted.
    var spent: Decimal {
        entries.reduce(Decimal.zero) { $1.isIncome ? $0 : $0 + $1.amount }
    }
}

struct TransactionsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.modelContext) private var context
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]

    @State private var search = ""
    @State private var editing: LedgerEntry?
    @State private var showingNew = false

    private var calendar: Calendar { Calendar.current }

    private var filtered: [LedgerEntry] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return entries }
        return entries.filter { entry in
            entry.merchant.localizedCaseInsensitiveContains(query)
                || entry.card.localizedCaseInsensitiveContains(query)
                || entry.note.localizedCaseInsensitiveContains(query)
                || settings.t(entry.category.titleKey).localizedCaseInsensitiveContains(query)
        }
    }

    private var sections: [DaySection] {
        Dictionary(grouping: filtered) { calendar.startOfDay(for: $0.date) }
            .map { DaySection(day: $0.key, entries: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(settings.t(.tabTransactions))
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
                .searchable(text: $search, prompt: Text(settings.t(.searchPrompt)))
                .sheet(isPresented: $showingNew) {
                    EntryEditorView(entry: nil)
                }
                .sheet(item: $editing) { entry in
                    EntryEditorView(entry: entry)
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        if entries.isEmpty {
            ContentUnavailableView {
                Label(settings.t(.emptyTitle), systemImage: "tray")
            }
            .background(Color.appBackground)
        } else if sections.isEmpty {
            ContentUnavailableView {
                Label(settings.t(.noResultsTitle), systemImage: "magnifyingglass")
            }
            .background(Color.appBackground)
        } else {
            List {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.entries) { entry in
                            Button {
                                editing = entry
                            } label: {
                                EntryRow(entry: entry)
                            }
                            .buttonStyle(.plain)
                            .listRowBackground(Color.appSurface)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    delete(entry)
                                } label: {
                                    Label(settings.t(.delete), systemImage: "trash")
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text(title(for: section.day))
                            Spacer()
                            Text(settings.money(section.spent))
                                .monospacedDigit()
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .brandBackground()
        }
    }

    private func title(for day: Date) -> String {
        if calendar.isDateInToday(day) {
            return settings.t(.today)
        }
        if calendar.isDateInYesterday(day) {
            return settings.t(.yesterday)
        }
        var style = Date.FormatStyle().weekday(.wide).day().month(.wide)
        if !calendar.isDate(day, equalTo: Date(), toGranularity: .year) {
            style = style.year()
        }
        return day.formatted(style.locale(settings.locale))
    }

    private func delete(_ entry: LedgerEntry) {
        withAnimation {
            context.delete(entry)
            try? context.save()
        }
    }
}
