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

        let titleAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: UIColor(Theme.textPrimary)
        ]

        // At the top of a screen the bar vanishes, so `GymBackground`'s gradient
        // and its gold glow — which is centred on the very top edge — run
        // unbroken behind the status bar and large title. An opaque bar here
        // clips the glow and leaves a flat black slab above the title, empty
        // until the title collapses into it.
        let atRest = UINavigationBarAppearance()
        atRest.configureWithTransparentBackground()
        atRest.backgroundColor = .clear
        atRest.shadowColor = .clear
        atRest.titleTextAttributes = titleAttributes
        atRest.largeTitleTextAttributes = titleAttributes

        // Once content scrolls underneath, the bar needs to be legible again:
        // a blur tinted toward the app's warm background, plus a hairline edge.
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundColor = UIColor(Theme.background).withAlphaComponent(0.7)
        scrolled.shadowColor = UIColor(Theme.stroke)
        scrolled.titleTextAttributes = titleAttributes
        scrolled.largeTitleTextAttributes = titleAttributes

        UINavigationBar.appearance().scrollEdgeAppearance = atRest
        UINavigationBar.appearance().compactScrollEdgeAppearance = atRest
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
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
