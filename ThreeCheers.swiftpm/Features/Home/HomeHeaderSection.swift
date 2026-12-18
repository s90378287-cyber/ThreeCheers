import SwiftUI

/// 홈 상단: TODAY / 제목 / 안내 문구
struct HomeHeaderSection: View {
    let date: Date
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack {
                Text("TODAY")
                    .font(TCFont.eyebrow)
                    .tracking(TCFont.eyebrowTracking)
                    .foregroundStyle(TCColor.accent)
                Spacer()
                Text(TCDateFormat.dayWithWeekday(date))
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }

            Text("오늘의 뿌듯")
                .font(TCFont.display)
                .foregroundStyle(TCColor.ink)
                .padding(.top, TCSpacing.xxs)

            // 두 줄로 나눠 보여 준다. 둘째 줄이 좁은 화면에서도 한 줄에 들어가게 살짝 줄일 수 있게 하고,
            // 손쉬운 사용 큰 글자에서는 줄이지 않고 자연스럽게 여러 줄로 감싼다.
            Text("작은 일도 좋아요,\n오늘 나를 뿌듯하게 한 순간을 남겨 보세요.")
                .font(TCFont.body)
                .foregroundStyle(TCColor.inkSecondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.85)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
