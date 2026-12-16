import SwiftUI

/// 오늘 작성한 칭찬 개수 카드
struct TodayCountCard: View {
    let count: Int

    private var message: String {
        count == 0 ? "아직 기록이 없어요. 작은 일도 좋아요." : "오늘도 나를 잘 돌보고 있어요."
    }

    var body: some View {
        TCCard(background: TCColor.lavenderSoft) {
            HStack(alignment: .center, spacing: TCSpacing.md) {
                VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                    Text("오늘의 칭찬")
                        .font(TCFont.callout)
                        .foregroundStyle(TCColor.inkSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xxs) {
                        Text("\(count)")
                            .font(TCFont.number)
                            .foregroundStyle(TCColor.lavenderDeep)
                            .contentTransition(.numericText())
                        Text("개")
                            .font(TCFont.headline)
                            .foregroundStyle(TCColor.ink)
                    }
                    Text(message)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "sparkles")
                    .font(.system(size: 36, weight: .light))
                    .foregroundStyle(TCColor.lavender)
                    .accessibilityHidden(true)
            }
        }
        .animation(.snappy, value: count)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("오늘의 칭찬 \(count)개")
        .accessibilityIdentifier("home.todayCount")
    }
}
