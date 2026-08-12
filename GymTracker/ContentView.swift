import SwiftUI

struct ContentView: View {
    @State private var selection: Tab = .home

    enum Tab: Hashable {
        case home, log, history, progress, settings
    }

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Theme.background)
        appearance.shadowColor = UIColor.white.withAlphaComponent(0.06)

        let item = appearance.stackedLayoutAppearance
        // 0.62 (was 0.42) so unselected tab labels approach WCAG AA.
        item.normal.iconColor = UIColor.white.withAlphaComponent(0.62)
        item.normal.titleTextAttributes = [.foregroundColor: UIColor.white.withAlphaComponent(0.62)]
        item.selected.iconColor = UIColor(Theme.accent)
        item.selected.titleTextAttributes = [.foregroundColor: UIColor(Theme.accent)]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = UIColor(Theme.background)
        navAppearance.shadowColor = .clear
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
    }

    var body: some View {
        TabView(selection: $selection) {
            HomeView()
                .tabItem { Label("Home", systemImage: "square.grid.3x3.fill") }
                .tag(Tab.home)

            LogTabView()
                .tabItem { Label("Log", systemImage: "plus.circle.fill") }
                .tag(Tab.log)

            HistoryView()
                .tabItem { Label("History", systemImage: "clock.fill") }
                .tag(Tab.history)

            ProgressTabView()
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
                .tag(Tab.progress)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(Tab.settings)
        }
        .tint(Theme.accent)
    }
}

#Preview {
    ContentView()
        .preferredColorScheme(.dark)
}
