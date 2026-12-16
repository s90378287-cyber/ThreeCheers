import SwiftUI

/// 홈 화면: 오늘의 칭찬 요약과 기록 시작 버튼, 오늘 작성한 목록.
struct HomeView: View {
    @Environment(PraiseStore.self) private var store
    @State private var isComposing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    HomeHeaderSection(date: .now)

                    TodayCountCard(count: store.todayEntries.count)

                    RecordActionSection(onTextRecord: { isComposing = true })

                    if !store.isPersistent {
                        TCNoticeBanner(
                            systemImage: "info.circle",
                            message: "지금은 저장 기능을 준비 중이라 앱을 완전히 종료하면 기록이 사라져요."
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
}
