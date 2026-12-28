import SwiftUI

struct RootView: View {
    @EnvironmentObject private var settings: AppSettings
    @State private var tab = Tab.overview

    private enum Tab: Hashable {
        case overview
        case transactions
        case settings
    }

    var body: some View {
        TabView(selection: $tab) {
            OverviewView(openTransactions: { tab = .transactions })
                .tabItem { Label(settings.t(.tabOverview), systemImage: "chart.pie.fill") }
                .tag(Tab.overview)

            TransactionsView()
                .tabItem { Label(settings.t(.tabTransactions), systemImage: "list.bullet") }
                .tag(Tab.transactions)

            SettingsView()
                .tabItem { Label(settings.t(.tabSettings), systemImage: "gearshape.fill") }
                .tag(Tab.settings)
        }
    }
}
