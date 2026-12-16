import SwiftUI

/// 하단 5개 탭으로 구성된 루트 화면.
struct RootTabView: View {
    @Environment(PraiseStore.self) private var store
    @State private var selectedTab: AppTab = LaunchOptions.initialTab

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label(AppTab.home.title, systemImage: AppTab.home.systemImage) }
                .tag(AppTab.home)

            PraiseCalendarView()
                .tabItem { Label(AppTab.calendar.title, systemImage: AppTab.calendar.systemImage) }
                .tag(AppTab.calendar)

            ComposeView()
                .tabItem { Label(AppTab.compose.title, systemImage: AppTab.compose.systemImage) }
                .tag(AppTab.compose)

            SummaryView()
                .tabItem { Label(AppTab.summary.title, systemImage: AppTab.summary.systemImage) }
                .tag(AppTab.summary)

            SettingsView()
                .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.systemImage) }
                .tag(AppTab.settings)
        }
        // 선택한 테마의 진한 포인트 색. View 본문에서 읽어야 테마를 바꿀 때 바로 반영된다.
        .tint(TCColor.accent)
        // 위젯을 누르면 ppudut://write · home · garden · summary 로 열린다 (위젯 편집에서 고른 화면)
        .onOpenURL { url in
            if let tab = AppTab(deepLink: url) { selectedTab = tab }
            if AppTab.opensGarden(url) { NotificationCenter.default.post(name: .ppudutShowGarden, object: nil) }
        }
        .alert(
            "문제가 생겼어요",
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }
}
