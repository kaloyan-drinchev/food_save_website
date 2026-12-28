import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @Query(sort: \LedgerEntry.date, order: .reverse) private var entries: [LedgerEntry]

    @State private var exporting = false
    @State private var showingNotificationsDenied = false

    /// Turning notifications on asks iOS for permission first.
    private var notificationsBinding: Binding<Bool> {
        Binding(
            get: { settings.notifications },
            set: { wanted in
                guard wanted else {
                    settings.notifications = false
                    return
                }
                Task { @MainActor in
                    let granted = await Notifier.requestAuthorization()
                    settings.notifications = granted
                    showingNotificationsDenied = !granted
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        AutomationGuideView()
                    } label: {
                        Label("Apple Pay", systemImage: "wave.3.right")
                    }
                    NavigationLink {
                        LimitsView()
                    } label: {
                        Label(settings.t(.monthlyLimits), systemImage: "gauge.with.dots.needle.67percent")
                    }
                    Toggle(isOn: notificationsBinding) {
                        Label(settings.t(.notifications), systemImage: "bell")
                    }
                    .tint(Color.accentColor)
                }
                .listRowBackground(Color.appSurface)

                Section {
                    Picker(settings.t(.theme), selection: $settings.theme) {
                        ForEach(ThemeChoice.allCases) { choice in
                            Text(settings.t(choice.titleKey)).tag(choice)
                        }
                    }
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
                .listRowBackground(Color.appSurface)

                Section {
                    Button {
                        exporting = true
                    } label: {
                        Label(settings.t(.exportCSV), systemImage: "square.and.arrow.up")
                    }
                    .disabled(entries.isEmpty)
                }
                .listRowBackground(Color.appSurface)
            }
            .brandBackground()
            .navigationTitle(settings.t(.tabSettings))
            .fileExporter(
                isPresented: $exporting,
                document: CSVDocument(text: CSVExport.text(for: entries)),
                contentType: .commaSeparatedText,
                defaultFilename: "mywallet"
            ) { _ in }
            .alert(settings.t(.notifyDeniedTitle), isPresented: $showingNotificationsDenied) {
                Button(settings.t(.ok), role: .cancel) {}
            } message: {
                Text(settings.t(.notifyDeniedBody))
            }
        }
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
