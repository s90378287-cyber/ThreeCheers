import SwiftUI

// 한 달 뿌듯 정원·꽃다발의 꽃 그림 화면 조각 (Canvas 벡터 그림, 색은 TCFlowerPalette).
// 결산 정원, 꽃다발, 공유 카드, 홈 화면 위젯이 같은 그림을 쓴다.
// 위젯 확장 타깃도 이 파일을 함께 컴파일한다 (ci/project.yml).

/// 정원 한 칸의 식물 (기록 0개 흙·새싹·잔디 / 1개 봉오리 / 2개 조금 핀 꽃 / 3개+ 활짝 핀 꽃과 반짝이).
/// 높이 40pt 기준으로 그리고, 다른 크기에서는 비율대로 커지거나 작아진다.
struct GardenPlotView: View {
    let flower: GardenFlower
    let count: Int
    var isFuture: Bool = false
    /// 칸마다 잎 모양을 조금씩 다르게 하는 고정 값 (보통 날짜 숫자)
    var seed: Int = 0
    /// nil 이면 지금 고른 테마
    var theme: AppTheme? = nil

    var body: some View {
        let theme = theme ?? ThemeManager.shared.selected
        let paint = TCFlowerPalette.paint(for: flower, theme: theme)
        let garden = TCFlowerPalette.garden(theme: theme)
        let look = GardenPlantLook(count: count)
        Canvas { context, size in
            TCFlowerPainter.drawPlot(context, size: size, flower: flower, look: look, isFuture: isFuture,
                                     seed: seed, paint: paint, garden: garden)
        }
        .accessibilityHidden(true)
    }
}

/// 꽃머리만 (범례·작은 표시용)
struct FlowerHeadView: View {
    let flower: GardenFlower
    var openness: CGFloat = 1
    var theme: AppTheme? = nil

    var body: some View {
        let theme = theme ?? ThemeManager.shared.selected
        let paint = TCFlowerPalette.paint(for: flower, theme: theme)
        let garden = TCFlowerPalette.garden(theme: theme)
        Canvas { context, size in
            let radius = min(size.width, size.height) / 2 * 0.9
            TCFlowerPainter.drawHead(context, flower: flower, center: CGPoint(x: size.width / 2, y: size.height / 2),
                                     radius: radius, openness: openness, paint: paint, garden: garden, seed: 7)
        }
        .accessibilityHidden(true)
    }
}
