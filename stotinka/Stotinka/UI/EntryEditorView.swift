import SwiftData
import SwiftUI

/// Sheet for adding a new entry (`entry == nil`) or changing an existing one.
struct EntryEditorView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let entry: LedgerEntry?

    @State private var amountText: String
    @State private var isIncome: Bool
    @State private var merchant: String
    @State private var category: SpendCategory
    @State private var date: Date
    @State private var card: String
    @State private var note: String
    /// True once the user has picked a category by hand, which stops the
    /// automatic suggestion from overriding it.
    @State private var categoryChosen = false
    @FocusState private var amountFocused: Bool

    init(entry: LedgerEntry?) {
        self.entry = entry
        _amountText = State(initialValue: entry.map { Self.editableText(for: $0.amount) } ?? "")
        _isIncome = State(initialValue: entry?.isIncome ?? false)
        _merchant = State(initialValue: entry?.merchant ?? "")
        _category = State(initialValue: Self.initialCategory(for: entry))
        _date = State(initialValue: entry?.date ?? Date())
        _card = State(initialValue: entry?.card ?? "")
        _note = State(initialValue: entry?.note ?? "")
    }

    private static func initialCategory(for entry: LedgerEntry?) -> SpendCategory {
        guard let entry, entry.category != .income else { return .other }
        return entry.category
    }

    /// "12,5" rather than "12,50 €": plain text the user can keep typing into.
    private static func editableText(for amount: Decimal) -> String {
        guard amount != 0 else { return "" }
        return amount.formatted(
            .number
                .grouping(.never)
                .precision(.fractionLength(0...2))
                .locale(AppSettings.shared.locale)
        )
    }

    /// The typed amount, or nil while it is not a number above zero.
    private var parsedAmount: Decimal? {
        guard let value = AmountParser.parse(amountText)?.value.magnitude, value > 0 else { return nil }
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        TextField("0", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .focused($amountFocused)
                        Text(settings.currencyCode)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Picker("", selection: $isIncome) {
                        Text(settings.t(.expense)).tag(false)
                        Text(settings.t(.income)).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                Section(settings.t(.details)) {
                    TextField(settings.t(.merchant), text: $merchant)
                        .autocorrectionDisabled()
                    DatePicker(settings.t(.date), selection: $date)
                    TextField(settings.t(.card), text: $card)
                        .autocorrectionDisabled()
                    TextField(settings.t(.note), text: $note, axis: .vertical)
                }

                if !isIncome {
                    Section(settings.t(.category)) {
                        categoryGrid
                    }
                }

                if let entry {
                    Section {
                        Button(role: .destructive) {
                            context.delete(entry)
                            try? context.save()
                            dismiss()
                        } label: {
                            Text(settings.t(.deleteTransaction))
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
            .navigationTitle(settings.t(entry == nil ? .newTransaction : .editTransaction))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(settings.t(.cancel)) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(settings.t(.save)) {
                        save()
                    }
                    .disabled(parsedAmount == nil)
                }
            }
            .onChange(of: merchant) { _, newValue in
                // Suggest a category while a new entry's merchant is typed.
                if entry == nil && !categoryChosen {
                    category = EntryRecorder.category(forMerchant: newValue, context: context)
                }
            }
            .onAppear {
                // Entries that arrived without an amount open ready for typing.
                amountFocused = parsedAmount == nil
            }
        }
    }

    private var categoryGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], spacing: 8) {
            ForEach(SpendCategory.expenseCases) { option in
                let selected = option == category
                Button {
                    category = option
                    categoryChosen = true
                } label: {
                    VStack(spacing: 6) {
                        CategoryBadge(category: option, size: 40)
                        Text(settings.t(option.titleKey))
                            .font(.caption2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        selected ? option.color.opacity(0.14) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(selected ? option.color : Color.clear, lineWidth: 1.5)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.vertical, 4)
    }

    private func save() {
        guard let amount = parsedAmount else { return }
        let cleanMerchant = merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanCard = card.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalCategory: SpendCategory = isIncome ? .income : category

        if let entry {
            // Changing the category of an existing entry teaches the app where
            // this merchant belongs.
            let recategorised = entry.category != finalCategory
            entry.amount = amount
            entry.isIncome = isIncome
            entry.merchant = cleanMerchant
            entry.category = finalCategory
            entry.date = date
            entry.card = cleanCard
            entry.note = cleanNote
            entry.needsReview = false
            if recategorised {
                EntryRecorder.learn(merchant: cleanMerchant, category: finalCategory, context: context)
            }
        } else {
            context.insert(
                LedgerEntry(
                    amount: amount,
                    isIncome: isIncome,
                    merchant: cleanMerchant,
                    category: finalCategory,
                    card: cleanCard,
                    note: cleanNote,
                    date: date
                )
            )
            if categoryChosen {
                EntryRecorder.learn(merchant: cleanMerchant, category: finalCategory, context: context)
            }
        }

        try? context.save()
        dismiss()
    }
}
