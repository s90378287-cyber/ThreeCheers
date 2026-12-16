import SwiftUI

/// 홈 화면: 오늘의 뿌듯 요약과 기록 시작 버튼, 오늘 작성한 목록.
struct HomeView: View {
    @Environment(PraiseStore.self) private var store
    @State private var isComposing = false
    @State private var isRecordingVoice = false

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

                    TodayCountCard(count: store.todayEntries.count)

                    // 글을 쓰지 않아도 탭 한 번으로 오늘의 뿌듯을 남긴다.
                    QuickPraiseChipsSection()

                    RecordActionSection(
                        onTextRecord: { isComposing = true },
                        onVoiceRecord: { isRecordingVoice = true }
                    )

                    if !store.isPersistent {
                        TCNoticeBanner(
                            systemImage: "info.circle",
                            message: "기기 저장소를 열지 못해 지금은 임시로 저장하고 있어요. 앱을 완전히 종료하면 기록이 사라져요."
                        )
                    }

                    TodayPraiseListSection(
                        entries: store.todayEntries,
                        onDelete: { store.delete($0) }
                    )
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
                .padding(.bottom, TCSpacing.xl)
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
        }
    }
}

#Preview("홈 - 빈 상태") {
    HomeView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        .environment(MonthFlowerSeedStore.shared)
        .environment(QuickChipStore.shared)
}
