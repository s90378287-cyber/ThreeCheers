import SwiftUI

/// 홈의 작성 도움 카드: 뿌듯함이 잘 안 떠오를 때 떠올려 볼 질문 3개.
struct PraisePromptHintCard: View {
    var body: some View {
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
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.promptHint")
    }

    /// 작성 도움 질문 (사용자 기록이 아니라 안내 문구)
    static let prompts = [
        String(localized: "오늘 미루지 않고 해낸 일이 있나요?", bundle: .l10n),
        String(localized: "누군가에게 친절했던 순간은요?", bundle: .l10n),
        String(localized: "힘들었지만 버텨 낸 나에게 한마디 해 주세요.", bundle: .l10n)
    ]
}

#Preview {
    PraisePromptHintCard()
        .padding()
}
