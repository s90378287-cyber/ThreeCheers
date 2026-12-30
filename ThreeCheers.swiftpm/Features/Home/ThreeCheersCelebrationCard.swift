import SwiftUI

/// 오늘의 3칸을 다 채웠을 때 3칸 카드 아래에 나타나는 축하 카드.
///
/// 모달로 흐름을 막지 않는다. 튀어 오르는 등장과 햅틱은 하루 한 번만(`HomeView` 가 정한다).
/// 그날 이미 축하를 봤다면 앱을 다시 열어도 카드만 조용히 보여 준다.
struct ThreeCheersCelebrationCard: View {
    let message: String
    let flower: GardenFlower
    /// 이번에 막 축하했는지 (앱을 다시 열어 조용히 보여 줄 때는 false)
    let isFresh: Bool
    /// 바뀔 때마다 반짝이 심볼이 한 번 튄다
    let sparkleTrigger: Int

    var body: some View {
        TCCard(background: TCColor.accentSoft) {
            HStack(alignment: .center, spacing: TCSpacing.sm) {
                VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                    HStack(spacing: TCSpacing.xxs) {
                        Image(systemName: "sparkles")
                            .font(TCFont.callout.weight(.semibold))
                            .symbolEffect(.bounce, value: sparkleTrigger)
                        Text("오늘의 3칸 완성")
                            .font(TCFont.caption.weight(.semibold))
                    }
                    .foregroundStyle(TCColor.accent)
                    Text(message)
                        .font(TCFont.callout)
                        .foregroundStyle(TCColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                GardenPlotView(flower: flower, count: DailyCheerGoal.target, seed: 1)
                    .frame(width: 52, height: 52)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("오늘의 3칸 완성. \(message)")
        .accessibilityValue(isFresh ? String(localized: "방금 축하했어요", bundle: .l10n, locale: L10n.locale) : String(localized: "오늘 이미 축하했어요", bundle: .l10n, locale: L10n.locale))
        .accessibilityIdentifier("home.cheers.celebration")
    }
}

#Preview("축하 카드") {
    ThreeCheersCelebrationCard(
        message: DailyCheerGoal.celebrationMessages(flowerName: GardenFlower.sunflower.label)[0],
        flower: .sunflower,
        isFresh: true,
        sparkleTrigger: 0
    )
    .padding()
    .tcScreenBackground()
}
