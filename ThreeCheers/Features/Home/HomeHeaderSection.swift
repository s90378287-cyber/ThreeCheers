import SwiftUI

/// 홈 상단: TODAY'S PRAISE / 제목 / 안내 문구
struct HomeHeaderSection: View {
    let date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack {
                Text("TODAY'S PRAISE")
                    .font(TCFont.eyebrow)
                    .tracking(TCFont.eyebrowTracking)
                    .foregroundStyle(TCColor.lavenderDeep)
                Spacer()
                Text(TCDateFormat.dayWithWeekday(date))
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }

            Text("오늘의 나를 칭찬해")
                .font(TCFont.display)
                .foregroundStyle(TCColor.ink)
                .padding(.top, TCSpacing.xxs)

            Text("오늘은 어떤 나를 칭찬해 줄까요?")
                .font(TCFont.body)
                .foregroundStyle(TCColor.inkSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
