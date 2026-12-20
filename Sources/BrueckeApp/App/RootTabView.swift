import SwiftUI
#if canImport(BrueckeCore)
import BrueckeCore
#endif

struct RootTabView: View {
    @State private var selectedTab: AppTab = .today

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayDashboardView()
                .tabItem {
                    Label("今日", systemImage: "sun.max.fill")
                }
                .tag(AppTab.today)

            LexiconView()
                .tabItem {
                    Label("词库", systemImage: "books.vertical.fill")
                }
                .tag(AppTab.lexicon)

            QuizHubView()
                .tabItem {
                    Label("测验", systemImage: "bolt.shield.fill")
                }
                .tag(AppTab.quiz)

            ProfileView()
                .tabItem {
                    Label("我的", systemImage: "chart.bar.fill")
                }
                .tag(AppTab.profile)
        }
    }
}

private enum AppTab: Hashable {
    case today
    case lexicon
    case quiz
    case profile
}
