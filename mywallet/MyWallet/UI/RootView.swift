import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var tab = RootView.initialTab

    private enum Tab: Hashable {
        case home
        case transactions
        case settings
    }

    private static var initialTab: Tab {
        #if DEBUG
        switch DebugLaunch.tab {
        case "transactions": return .transactions
        case "settings": return .settings
        default: break
        }
        #endif
        return .home
    }

    var body: some View {
        TabView(selection: $tab) {
            HomeView(openTransactions: { tab = .transactions })
                .tabItem { Label(settings.t(.tabHome), systemImage: "house.fill") }
                .tag(Tab.home)

            TransactionsView()
                .tabItem { Label(settings.t(.tabTransactions), systemImage: "list.bullet") }
                .tag(Tab.transactions)

            SettingsView()
                .tabItem { Label(settings.t(.tabSettings), systemImage: "gearshape.fill") }
                .tag(Tab.settings)
        }
        .task {
            #if DEBUG
            DemoData.seedIfRequested()
            await DemoData.runSelfCheckIfRequested()
            #endif
            await settings.askForNotificationsOnce()
        }
    }
}
