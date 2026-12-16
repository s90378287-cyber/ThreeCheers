import SwiftUI

/// '꽃씨 도착' 안내: 새 달의 꽃씨를 받으면 홈 위에 한 번 보여 주고, '확인'을 누르면 닫는다.
/// 꽃씨 그림은 이모지 대신 정원과 같은 벡터 새싹 · 꽃 그림을 쓴다.
struct FlowerSeedArrivalCard: View {
    @Environment(MonthFlowerSeedStore.self) private var seeds

    var body: some View {
        if let arrival = seeds.arrival() {
            let message = MonthFlowerSeedStore.arrivalMessage(month: arrival.month, flower: arrival.flower)
            TCCard {
                HStack(alignment: .center, spacing: TCSpacing.sm) {
                    ZStack(alignment: .bottomTrailing) {
                        GardenPlotView(flower: arrival.flower, count: 0, seed: 0)
                            .frame(width: 44, height: 40)
                        FlowerHeadView(flower: arrival.flower)
                            .frame(width: 22, height: 22)
                            .offset(x: 6, y: -2)
                    }
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                        Text("꽃씨 도착")
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.accent)
                        Text(message)
                            .font(TCFont.callout)
                            .foregroundStyle(TCColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Button("확인") {
                        withAnimation { seeds.dismissArrival() }
                    }
                    .font(TCFont.caption.weight(.semibold))
                    .foregroundStyle(TCColor.accent)
                    .accessibilityIdentifier("home.seed.dismiss")
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("home.seed")
        }
    }
}
