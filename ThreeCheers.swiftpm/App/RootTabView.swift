import SwiftUI

/// 하단 4개 탭(홈 · 캘린더 · 결산 · 설정)으로 구성된 루트 화면.
/// 글 기록은 홈의 기록 버튼·오늘의 뿌듯 3칸에서, 위젯 '바로 쓰기'(ppudut://write)는 홈 + 글 작성 시트로 연다.
struct RootTabView: View {
    @Environment(PraiseStore.self) private var store
    /// 언어를 바꾸면 화면을 새로 만들므로(ThreeCheersApp 의 `.id`) 보던 탭을 기억해 둔다
    @State private var selectedTab: AppTab = AppTab.lastSelected ?? LaunchOptions.initialTab

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label(AppTab.home.title, systemImage: AppTab.home.systemImage) }
                .tag(AppTab.home)

            PraiseCalendarView()
                .tabItem { Label(AppTab.calendar.title, systemImage: AppTab.calendar.systemImage) }
                .tag(AppTab.calendar)

            SummaryView()
                .tabItem { Label(AppTab.summary.title, systemImage: AppTab.summary.systemImage) }
                .tag(AppTab.summary)

            SettingsView()
                .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.systemImage) }
                .tag(AppTab.settings)
        }
        .onChange(of: selectedTab) { _, tab in AppTab.lastSelected = tab }
        // 선택한 테마의 진한 포인트 색. View 본문에서 읽어야 테마를 바꿀 때 바로 반영된다.
        .tint(TCColor.accent)
        // 위젯을 누르면 ppudut://write · home · garden · summary 로 열린다 (위젯 편집에서 고른 화면)
        .onOpenURL { url in
            if let tab = AppTab(deepLink: url) { selectedTab = tab }
            if AppTab.opensGarden(url) { AppRouter.shared.requestGarden() }
            if AppTab.opensComposer(url) { AppRouter.shared.requestComposer() }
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
