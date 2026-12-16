import SwiftUI

/// 기록하기 탭: 기록 방식을 고르는 화면.
struct ComposeView: View {
    @Environment(PraiseStore.self) private var store
    @State private var isComposing = LaunchOptions.opensComposer
    @State private var isRecordingVoice = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    VStack(alignment: .leading, spacing: TCSpacing.xs) {
                        Text("RECORD")
                            .font(TCFont.eyebrow)
                            .tracking(TCFont.eyebrowTracking)
                            .foregroundStyle(TCColor.accent)
                        Text("뿌듯 기록하기")
                            .font(TCFont.display)
                            .foregroundStyle(TCColor.ink)
                        Text("편한 방식으로 오늘의 뿌듯을 남겨 주세요.")
                            .font(TCFont.body)
                            .foregroundStyle(TCColor.inkSecondary)
                    }

                    RecordActionSection(
                        onTextRecord: { isComposing = true },
                        onVoiceRecord: { isRecordingVoice = true }
                    )

                    QuickPraiseChipsSection()

                    TCCard {
                        VStack(alignment: .leading, spacing: TCSpacing.xs) {
                            Text("뿌듯함이 잘 안 떠오를 땐")
                                .font(TCFont.headline)
                                .foregroundStyle(TCColor.ink)
                            ForEach(Self.prompts, id: \.self) { prompt in
                                Label(prompt, systemImage: "lightbulb")
                                    .font(TCFont.callout)
                                    .foregroundStyle(TCColor.inkSecondary)
                            }
                        }
                    }

                    Text("오늘 \(store.todayEntries.count)개의 뿌듯을 남겼어요.")
                        .font(TCFont.callout)
                        .foregroundStyle(TCColor.inkSecondary)
                        .frame(maxWidth: .infinity)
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

    /// 작성 도움 질문 (사용자 기록이 아니라 안내 문구)
    private static let prompts = [
        "오늘 미루지 않고 해낸 일이 있나요?",
        "누군가에게 친절했던 순간은요?",
        "힘들었지만 버텨 낸 나에게 한마디 해 주세요."
    ]
}

#Preview {
    ComposeView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        .environment(QuickChipStore.shared)
}
