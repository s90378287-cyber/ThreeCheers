import SwiftUI

/// 홈 화면: 오늘의 뿌듯 요약과 기록 시작 버튼, 오늘 작성한 목록.
struct HomeView: View {
    @Environment(PraiseStore.self) private var store
    /// 글 작성 시트. 위젯 '바로 쓰기'(ppudut://write)와 캡처용 `-openComposer YES` 는 AppRouter 부탁으로 연다.
    @State private var isComposing = false
    @State private var isRecordingVoice = false
    /// 길게 눌러 '수정'을 고른 기록. 값이 있으면 글 작성 시트를 수정 모드로 연다.
    @State private var editingEntry: PraiseEntry?
    /// 마지막으로 3칸 축하를 보여 준 날 ("yyyy-MM-dd"). 하루 한 번만 튀어 오르고 햅틱을 울린다.
    @AppStorage(DailyCheerGoal.celebratedDayKey) private var lastCelebratedDay = ""
    /// 이번에 막 축하했는지 (앱을 다시 열면 false 로 시작해 카드만 조용히 보인다)
    @State private var celebratedNow = false
    @State private var celebrationTrigger = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    HomeHeaderSection(date: .now)

                    // 새 달의 꽃씨를 받았을 때 한 번 (확인하면 닫힘)
                    FlowerSeedArrivalCard()

                    // 기록이 30개 이상 쌓이면 앱을 열 때 예전 기록 하나를 무작위로 보여 준다.
                    if let pastPraise = store.pastPraise {
                        PastPraiseCard(entry: pastPraise, calendar: store.calendar)
                    }

                    // 하루 세 번 칭찬: 오늘의 뿌듯 3칸 (빈 칸을 누르면 글 기록)
                    TodayCountCard(
                        entries: store.todayEntries,
                        flower: todayFlower,
                        onAdd: { isComposing = true }
                    )

                    // 3칸을 다 채우면 축하 카드 (모달 없이 아래에 나타난다)
                    if showsCelebration {
                        ThreeCheersCelebrationCard(
                            message: DailyCheerGoal.celebrationMessage(
                                flowerName: todayFlower.label, date: .now, calendar: store.calendar
                            ),
                            flower: todayFlower,
                            isFresh: celebratedNow,
                            sparkleTrigger: celebrationTrigger
                        )
                        .transition(
                            .asymmetric(
                                insertion: .scale(scale: 0.82, anchor: .top).combined(with: .opacity),
                                removal: .opacity
                            )
                        )
                    }

                    // 글을 쓰지 않아도 탭 한 번으로 오늘의 뿌듯을 남긴다.
                    QuickPraiseChipsSection()

                    RecordActionSection(
                        onTextRecord: { isComposing = true },
                        onVoiceRecord: { isRecordingVoice = true }
                    )

                    // 뿌듯함이 잘 안 떠오를 때 떠올려 볼 질문
                    PraisePromptHintCard()

                    if !store.isPersistent {
                        TCNoticeBanner(
                            systemImage: "info.circle",
                            message: String(localized: "기기 저장소를 열지 못해 지금은 임시로 저장하고 있어요. 앱을 완전히 종료하면 기록이 사라져요.", bundle: .l10n, locale: L10n.locale)
                        )
                    }

                    TodayPraiseListSection(
                        entries: store.todayEntries,
                        onEdit: { editingEntry = $0 },
                        onDelete: { store.delete($0) }
                    )
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
                .padding(.bottom, TCSpacing.xl)
            }
            .onChange(of: store.todayEntries.count, initial: true) { _, count in
                updateCelebration(count: count)
            }
            .sensoryFeedback(.success, trigger: celebrationTrigger)
            // 위젯 '바로 쓰기'로 열면 홈에서 글 작성 시트를 바로 띄운다 (앱이 꺼져 있었어도 남은 부탁을 처리).
            // 앱이 막 켜지는 순간에는 홈이 아직 창에 붙기 전이라 시트 요청이 무시되므로 (2026-12-21 실행 50785465753
            // 캡처에서 확인) 잠깐 기다린 뒤 연다.
            .task(id: AppRouter.shared.composerRequests) {
                guard AppRouter.shared.hasPendingComposerRequest else { return }
                try? await Task.sleep(for: .milliseconds(600))
                guard !Task.isCancelled, AppRouter.shared.takeComposerRequest(), !isRecordingVoice else { return }
                isComposing = true
            }
            .sheet(isPresented: $isRecordingVoice) {
                VoiceRecordSheet()
                    .environment(store)
            }
            .tcScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $isComposing) {
                PraiseEditorSheet()
                    .environment(store)
            }
            .sheet(item: $editingEntry) { entry in
                PraiseEditorSheet(editing: entry)
                    .environment(store)
            }
        }
    }

    /// 이번 달 꽃 (꽃씨로 받은 꽃)
    private var todayFlower: GardenFlower { PraiseGarden.seededFlower(for: .now) }

    private var todayKey: String { DailyCheerGoal.dayKey(.now, calendar: store.calendar) }

    /// 3칸이 찼고, 오늘 축하를 이미 봤거나 지금 막 축하했을 때
    private var showsCelebration: Bool {
        DailyCheerGoal.isComplete(store.todayEntries.count) && (celebratedNow || lastCelebratedDay == todayKey)
    }

    /// 오늘 개수가 3에 닿는 순간(또는 다른 탭·위젯에서 채우고 홈을 처음 볼 때) 하루 한 번 축하한다.
    private func updateCelebration(count: Int) {
        guard DailyCheerGoal.isComplete(count) else {
            celebratedNow = false
            return
        }
        guard DailyCheerGoal.shouldCelebrate(count: count, lastCelebratedDay: lastCelebratedDay, today: todayKey) else { return }
        // 저장한 날짜와 함께 카드가 나타나므로 둘 다 같은 spring 안에서 바꾼다 (살짝 튀어 오르며 등장)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
            lastCelebratedDay = todayKey
            celebratedNow = true
        }
        celebrationTrigger += 1
    }
}

#Preview("홈 - 빈 상태") {
    HomeView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        .environment(MonthFlowerSeedStore.shared)
        .environment(QuickChipStore.shared)
        .environment(CustomCategoryStore.shared)
}
