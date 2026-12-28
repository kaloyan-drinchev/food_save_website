import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.modelContext) private var context
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]

    @State private var exporting = false
    @State private var confirmingErase = false
    @State private var showingNotificationsDenied = false

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var notifyBinding: Binding<Bool> {
        Binding(
            get: { settings.notifyOnAutoLog },
            set: { wanted in
                guard wanted else {
                    settings.notifyOnAutoLog = false
                    return
                }
                Task { @MainActor in
                    let granted = await Notifier.requestAuthorization()
                    settings.notifyOnAutoLog = granted
                    showingNotificationsDenied = !granted
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(settings.t(.appearance)) {
                    Picker(settings.t(.theme), selection: $settings.theme) {
                        ForEach(ThemeChoice.allCases) { choice in
                            Text(settings.t(choice.titleKey)).tag(choice)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker(settings.t(.language), selection: $settings.language) {
                        Text(settings.t(.languageSystem)).tag(LanguageChoice.system)
                        Text(verbatim: "English").tag(LanguageChoice.en)
                        Text(verbatim: "Български").tag(LanguageChoice.bg)
                    }

                    Picker(settings.t(.currency), selection: $settings.currencyCode) {
                        ForEach(AppSettings.currencies, id: \.self) { code in
                            Text(verbatim: code).tag(code)
                        }
                    }
                }

                Section(settings.t(.automation)) {
                    NavigationLink {
                        AutomationGuideView()
                    } label: {
                        Label(settings.t(.automationGuide), systemImage: "wave.3.right")
                    }
                    Toggle(isOn: notifyBinding) {
                        Label(settings.t(.notifyToggle), systemImage: "bell")
                    }
                }

                Section(settings.t(.data)) {
                    Button {
                        exporting = true
                    } label: {
                        Label(settings.t(.exportCSV), systemImage: "square.and.arrow.up")
                    }
                    .disabled(entries.isEmpty)

                    Button(role: .destructive) {
                        confirmingErase = true
                    } label: {
                        Label(settings.t(.eraseAll), systemImage: "trash")
                    }
                    .disabled(entries.isEmpty)
                }

                Section {
                    LabeledContent(settings.t(.version), value: appVersion)
                } header: {
                    Text(settings.t(.about))
                } footer: {
                    Text(settings.t(.privacyNote))
                }
            }
            .navigationTitle(settings.t(.tabSettings))
            .fileExporter(
                isPresented: $exporting,
                document: CSVDocument(text: CSVExport.text(for: entries)),
                contentType: .commaSeparatedText,
                defaultFilename: "stotinka"
            ) { _ in }
            .confirmationDialog(
                settings.t(.eraseConfirmTitle),
                isPresented: $confirmingErase,
                titleVisibility: .visible
            ) {
                Button(settings.t(.eraseConfirmAction), role: .destructive) {
                    eraseAll()
                }
                Button(settings.t(.cancel), role: .cancel) {}
            } message: {
                Text(settings.t(.eraseConfirmBody))
            }
            .alert(settings.t(.notifyDeniedTitle), isPresented: $showingNotificationsDenied) {
                Button(settings.t(.ok), role: .cancel) {}
            } message: {
                Text(settings.t(.notifyDeniedBody))
            }
        }
    }

    private func eraseAll() {
        for entry in entries {
            context.delete(entry)
        }
        if let rules = try? context.fetch(FetchDescriptor<MerchantRule>()) {
            for rule in rules {
                context.delete(rule)
            }
        }
        try? context.save()
    }
}

/// Builds the spreadsheet export.
enum CSVExport {
    static func text(for entries: [LedgerEntry]) -> String {
        let formatter = ISO8601DateFormatter()
        var lines = ["date,type,amount,merchant,category,card,note,source"]
        for entry in entries {
            let fields = [
                formatter.string(from: entry.date),
                entry.isIncome ? "income" : "expense",
                NSDecimalNumber(decimal: entry.amount).stringValue,
                entry.merchant,
                entry.category.rawValue,
                entry.card,
                entry.note,
                entry.source.rawValue,
            ]
            lines.append(fields.map(escape).joined(separator: ","))
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func escape(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }

    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}
