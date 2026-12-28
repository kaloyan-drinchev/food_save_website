import SwiftUI
import SwiftData

@main
struct StotinkaApp: App {
    @StateObject private var settings = AppSettings.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environment(\.locale, settings.locale)
                .preferredColorScheme(settings.theme.colorScheme)
        }
        .modelContainer(Persistence.container)
    }
}
