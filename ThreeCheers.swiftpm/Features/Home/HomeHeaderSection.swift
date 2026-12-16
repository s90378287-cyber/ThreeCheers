import SwiftUI

/// 홈 상단: TODAY / 제목 / 안내 문구
struct HomeHeaderSection: View {
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack {
                Text("TODAY")
                    .font(TCFont.eyebrow)
                    .tracking(TCFont.eyebrowTracking)
                    .foregroundStyle(TCColor.lavenderDeep)
                Spacer()
                Text(TCDateFormat.dayWithWeekday(date))
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }

            Text("오늘의 뿌듯")
                .font(TCFont.display)
                .foregroundStyle(TCColor.ink)
                .padding(.top, TCSpacing.xxs)

            Text("작은 일도 좋아요, 오늘 나를 뿌듯하게 한 순간을 남겨 보세요.")
                .font(TCFont.body)
                .foregroundStyle(TCColor.inkSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
