import SwiftUI

/// 뿌듯 앱 진입점.
@main
struct ThreeCheersApp: App {
    /// 기본은 SwiftData(기기에 저장). 열지 못하면 임시 저장으로 대신 실행한다.
    @State private var store = PraiseStore(
        repository: PersistenceController.makeRepository(),
        pastPraiseRule: LaunchOptions.pastPraiseRule
    )
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // 제목용 둥근 고딕(나눔스퀘어라운드)을 화면을 그리기 전에 등록한다.
        TCFontLoader.registerBundledFonts()

        #if DEBUG
        LaunchOptions.applyAppLanguageIfRequested()
        DebugSelfTest.runIfRequested()
        LaunchOptions.resetCheerCelebrationIfRequested()
        #endif
        // 이번 달 꽃씨가 아직 없으면 받는다 (24종 중 무작위, 한 번 정하면 그대로)
        MonthFlowerSeedStore.shared.prepareMonth()
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if LaunchOptions.rendersFlowerGallery {
                DebugFlowerGallery()
            } else {
                mainView
            }
            #else
            mainView
            #endif
        }
    }

    private func publishWidgetSnapshot() {
        // 위젯의 빠른 칩으로 남긴 뿌듯을 먼저 기록으로 옮긴다 (옮긴 게 있으면 entries 가 바뀌어 다시 불린다)
        if store.importWidgetQuickPraises() > 0 { return }
        WidgetSnapshotPublisher.publish(entries: store.entries, theme: ThemeManager.shared.selected, calendar: store.calendar)
    }

    private var mainView: some View {
        RootTabView()
            // 코드에서 만든 글자(String(localized:bundle: .l10n, locale: L10n.locale))까지 새 언어로 다시 계산되게 화면을 새로 만든다
            // (앱 언어: 설정 > 언어 / Language → AppLanguageSettings)
            .id(AppLanguageSettings.shared.selected)
            // SwiftUI 글자(Text("…") 등)·날짜 형식이 고른 언어를 따르게 한다
            .environment(\.locale, L10n.locale)
            .environment(store)
            .environment(ThemeManager.shared)
            // 다크 모드 대응 전까지 라이트 모드로 고정
            .preferredColorScheme(.light)
            .onChange(of: scenePhase) { _, phase in
                // 다음 날 다시 열면 "그때의 뿌듯"을 새로 고른다.
                if phase == .active {
                    // 새 달이면 이번 달 꽃씨를 받는다 (받으면 홈·결산에 '꽃씨 도착' 안내)
                    MonthFlowerSeedStore.shared.prepareMonth()
                    QuickChipStore.shared.reload()
                    store.refreshPastPraiseIfNewDay()
                    publishWidgetSnapshot()
                }
            }
            // 기록·테마가 바뀌면 홈 화면 위젯 요약을 새로 남긴다
            .onChange(of: store.entries, initial: true) { _, _ in publishWidgetSnapshot() }
            .onChange(of: ThemeManager.shared.selected) { _, _ in publishWidgetSnapshot() }
            // 빠른 뿌듯 칩을 만들거나 고치면 위젯의 칩 선택지·빠른 뿌듯 위젯도 새로 그린다
            .onChange(of: QuickChipStore.shared.chips) { _, _ in WidgetSnapshotPublisher.reloadWidgets() }
            // 언어를 바꾸면 기본 칩 문구·위젯·예약된 알림 문구를 새 언어로 바꾼다
            .onChange(of: AppLanguageSettings.shared.selected) { _, _ in
                QuickChipStore.shared.reload()
                // 위젯 요약(오늘의 기록 줄·언어)을 새 언어로 다시 남기고 위젯을 새로 그린다
                publishWidgetSnapshot()
                WidgetSnapshotPublisher.reloadWidgets()
                Task { await ReminderSettings.shared.activateOnLaunch() }
            }
            .environment(MonthFlowerSeedStore.shared)
            .environment(QuickChipStore.shared)
            .environment(CustomCategoryStore.shared)
            .task {
                // 켜 둔 '기록 알림'이 있으면 예약을 다시 맞춘다. (권한을 새로 묻지 않음)
                await ReminderSettings.shared.activateOnLaunch()
            }
    }
}
