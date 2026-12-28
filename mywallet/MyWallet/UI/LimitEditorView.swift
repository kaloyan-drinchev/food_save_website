import SwiftUI

/// Small sheet for setting or removing one category's monthly limit.
struct LimitEditorView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private let category: SpendCategory
    @State private var text: String
    @FocusState private var focused: Bool

    init(category: SpendCategory) {
        self.category = category
        let settings = AppSettings.shared
        _text = State(initialValue: settings.limit(for: category).map(settings.plainNumber) ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(settings.t(.monthlyLimit)) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        TextField("0", text: $text)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .focused($focused)
                        Text(settings.currencyCode)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.appSurface)

                if settings.limit(for: category) != nil {
                    Section {
                        Button(role: .destructive) {
                            settings.setLimit(nil, for: category)
                            dismiss()
                        } label: {
                            Text(settings.t(.removeLimit))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .listRowBackground(Color.appSurface)
                }
            }
            .brandBackground()
            .navigationTitle(settings.t(category.titleKey))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(settings.t(.cancel)) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(settings.t(.save)) {
                        // An empty or zero amount means no limit.
                        settings.setLimit(AmountParser.parse(text)?.value.magnitude, for: category)
                        dismiss()
                    }
                }
            }
            .onAppear {
                focused = true
            }
        }
        .presentationDetents([.medium])
    }
}

/// All categories with their limits, reached from Settings.
struct LimitsView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var editing: SpendCategory?

    var body: some View {
        List(SpendCategory.expenseCases) { category in
            Button {
                editing = category
            } label: {
                HStack(spacing: 12) {
                    CategoryBadge(category: category, size: 34)
                    Text(settings.t(category.titleKey))
                    Spacer()
                    if let limit = settings.limit(for: category) {
                        Text(settings.money(limit, compact: true))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "plus")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(Color.appSurface)
        }
        .brandBackground()
        .navigationTitle(settings.t(.monthlyLimits))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing) { category in
            LimitEditorView(category: category)
        }
    }
}
