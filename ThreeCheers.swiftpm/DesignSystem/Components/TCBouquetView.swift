import SwiftUI

/// 「나에게 주는 꽃다발」 그림. 배치는 `PraiseBouquet.layout()`, 꽃은 `TCFlowerPainter`, 색은 `TCFlowerPalette`.
/// 가로:세로 = 1 : 1.1 상자에 그린다 (결산 카드, 공유 카드가 같은 그림을 쓴다).
struct TCBouquetView: View {
    let bouquet: PraiseBouquet
    /// nil 이면 지금 고른 테마
    var theme: AppTheme? = nil

    static let aspectRatio: CGFloat = 1 / 1.1

    var body: some View {
        let theme = theme ?? ThemeManager.shared.selected
        let garden = TCFlowerPalette.garden(theme: theme)
        let paints = Dictionary(uniqueKeysWithValues: GardenFlower.allCases.map {
            ($0, TCFlowerPalette.paint(for: $0, theme: theme))
        })
        let placements = bouquet.layout()
        Canvas { context, size in
            TCBouquetPainter.draw(context, size: size, placements: placements, paints: paints, garden: garden)
        }
        .aspectRatio(Self.aspectRatio, contentMode: .fit)
    }
}

/// 꽃다발 그리기 (3단 겹침, 꽃 캐릭터와 같은 굵은 선 카툰 스타일 · 플랫 채움):
/// 뒤 포장지 두 장 → ① 뒷단 초록 풀 · 위쪽 큰 꽃 → ② 중간단 메인 꽃
/// → ③ 앞단 봉오리 · 작은 잎 · 새싹 → 반짝이 → 앞 포장지 두 장(겹침 · 접힌 모서리) → 리본
enum TCBouquetPainter {
    static func draw(
        _ context: GraphicsContext,
        size: CGSize,
        placements: [PraiseBouquet.Placement],
        paints: [GardenFlower: TCFlowerPaint],
        garden: TCGardenPaint
    ) {
        let w = size.width
        let h = size.height
        func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * w, y: p.y * h) }
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: w * x, y: h * y) }
        let tie = point(PraiseBouquet.tiePoint)
        let bottom = at(0.5, 0.985)
        // 꽃·잎·포장지·리본이 모두 같은 굵은 외곽선
        let line = max(0.8, w * 0.0052)

        // 1) 뒤 포장지: 꽃다발을 뒤에서 감싸는 두 장 (왼쪽 · 오른쪽이 살짝 엇갈려 겹친다)
        var backLeft = Path()
        backLeft.move(to: at(0.5, 0.93))
        backLeft.addLine(to: at(0.07, 0.42))
        backLeft.addQuadCurve(to: at(0.27, 0.15), control: at(0.06, 0.22))
        backLeft.addQuadCurve(to: at(0.43, 0.11), control: at(0.34, 0.15))
        backLeft.addLine(to: at(0.58, 0.62))
        backLeft.closeSubpath()
        var backRight = Path()
        backRight.move(to: at(0.5, 0.93))
        backRight.addLine(to: at(0.93, 0.42))
        backRight.addQuadCurve(to: at(0.73, 0.15), control: at(0.94, 0.22))
        backRight.addQuadCurve(to: at(0.57, 0.11), control: at(0.66, 0.15))
        backRight.addLine(to: at(0.42, 0.62))
        backRight.closeSubpath()
        TCFlowerPainter.ink(context, backLeft, fill: garden.wrapShade, line: garden.outline, width: line)
        TCFlowerPainter.ink(context, backRight, fill: garden.wrap, line: garden.outline, width: line)

        let flowers = placements.filter(\.isFlower)

        // 2) ① 뒷단 초록 풀 (줄기와 함께)
        for item in placements where item.layer == 0 {
            if case let .green(kind) = item.kind {
                drawGreen(context, kind: kind, tip: point(item.point), length: item.size * w, from: tie, seed: item.seed,
                          garden: garden, width: w, line: line)
            }
        }

        // 3) 꽃 줄기: 묶는 곳으로 모인다 (꽃머리 뒤)
        for item in flowers {
            let end = point(item.point)
            TCFlowerPainter.drawStem(context, from: CGPoint(x: tie.x + (end.x - tie.x) * 0.04, y: tie.y), to: end,
                                     bend: (end.x - tie.x) * -0.12, width: max(0.8, w * 0.008), color: garden.stem,
                                     lineWidth: line * 0.6, outline: garden.outline)
        }
        // 묶은 아래 줄기 다발 (앞 포장지 고깔 안에 다 숨도록 고깔 끝보다 위에서 끝낸다)
        for offset in [-0.028, -0.009, 0.009, 0.028] {
            TCFlowerPainter.drawStem(context, from: tie, to: CGPoint(x: bottom.x + w * CGFloat(offset), y: h * 0.9),
                                     bend: 0, width: max(0.8, w * 0.01), color: garden.stem, lineWidth: line * 0.6,
                                     outline: garden.outline)
        }

        // 4) ① 뒷단 큰 꽃 → ② 중간단 메인 꽃 (각 단에서 위쪽부터 그려 아래 꽃이 앞에 겹친다)
        for layer in [0, 1] {
            for item in flowers.filter({ $0.layer == layer }).sorted(by: { $0.point.y < $1.point.y }) {
                drawFlower(context, item: item, at: point(item.point), width: w, paints: paints, garden: garden, line: line)
            }
        }

        // 6) ③ 앞단: 봉오리 · 작은 잎 · 새싹
        for item in placements.filter({ $0.layer == 2 }).sorted(by: { $0.point.y < $1.point.y }) {
            let spot = point(item.point)
            switch item.kind {
            case .flower:
                drawFlower(context, item: item, at: spot, width: w, paints: paints, garden: garden, line: line)
            case let .green(kind):
                if kind == .leaf {
                    TCFlowerPainter.drawLeaf(context, at: spot, angle: .degrees(item.angle), length: item.size * w,
                                             width: item.size * w * 0.42, seed: item.seed, garden: garden, lineWidth: line)
                } else {
                    drawGreen(context, kind: kind, tip: spot, length: item.size * w, from: tie, seed: item.seed,
                              garden: garden, width: w, line: line)
                }
            case .sprout:
                for side in [-38.0, 38.0] {
                    TCFlowerPainter.drawLeaf(context, at: spot, angle: .degrees(item.angle + side), length: item.size * w,
                                             width: item.size * w * 0.5, seed: item.seed + Int(side), garden: garden,
                                             detailed: false, lineWidth: line)
                }
            }
        }

        // 7) 반짝이
        if !flowers.isEmpty {
            for (index, spot) in [(0.13, 0.2), (0.87, 0.24), (0.08, 0.5), (0.92, 0.48), (0.5, 0.07)].enumerated() {
                context.fill(
                    TCFlowerPainter.sparklePath(center: at(CGFloat(spot.0), CGFloat(spot.1)),
                                                size: w * (index.isMultiple(of: 2) ? 0.02 : 0.014)),
                    with: .color(garden.sparkle.opacity(0.9))
                )
            }
        }

        // 8) 앞 포장지: 왼쪽 장 위에 오른쪽 장이 겹쳐 감싼다 (아래가 모인 고깔)
        var left = Path()
        left.move(to: bottom)
        left.addLine(to: at(0.1, 0.565))
        left.addQuadCurve(to: at(0.62, 0.675), control: at(0.33, 0.715))
        left.closeSubpath()
        var right = Path()
        right.move(to: bottom)
        right.addLine(to: at(0.9, 0.585))
        right.addQuadCurve(to: at(0.38, 0.69), control: at(0.66, 0.72))
        right.closeSubpath()
        TCFlowerPainter.ink(context, left, fill: garden.wrap, line: garden.outline, width: line)
        TCFlowerPainter.ink(context, right, fill: garden.wrapShade, line: garden.outline, width: line)
        // 오른쪽 장 위 모서리가 살짝 접혀 안쪽 면이 보인다
        var fold = Path()
        fold.move(to: at(0.9, 0.585))
        fold.addLine(to: at(0.8, 0.615))
        fold.addLine(to: at(0.865, 0.665))
        fold.closeSubpath()
        TCFlowerPainter.ink(context, fold, fill: garden.paper, line: garden.outline, width: line)
        // 종이 결 (가는 선 두 줄)
        for x in [0.36, 0.64] {
            var grain = Path()
            grain.move(to: at(CGFloat(x), 0.72))
            grain.addLine(to: CGPoint(x: w * (0.5 + (CGFloat(x) - 0.5) * 0.3), y: h * 0.9))
            TCFlowerPainter.pen(context, grain, color: garden.outline.opacity(0.35), width: line * 0.6)
        }

        // 7) 리본: 고리 두 개 + 꼬리 두 개 + 매듭
        let knot = CGPoint(x: tie.x, y: tie.y + h * 0.02)
        for side in [-1.0, 1.0] {
            TCFlowerPainter.drawPetal(context, at: knot, angle: .degrees(side * 150), length: w * 0.15, width: w * 0.055,
                                      tip: .round, seed: 900 + Int(side), base: garden.ribbon, light: garden.ribbonLight,
                                      shade: garden.ribbon, line: garden.outline, detailed: false, lineWidth: line)
        }
        for side in [-1.0, 1.0] {
            var loop = context
            loop.translateBy(x: knot.x, y: knot.y)
            loop.rotate(by: .degrees(side * -22))
            let rect = CGRect(x: side > 0 ? w * 0.01 : -w * 0.13, y: -w * 0.04, width: w * 0.12, height: w * 0.08)
            TCFlowerPainter.ink(loop, Path(ellipseIn: rect), fill: garden.ribbon, line: garden.outline, width: line)
            TCFlowerPainter.ink(loop, Path(ellipseIn: rect.insetBy(dx: rect.width * 0.3, dy: rect.height * 0.32)),
                                fill: garden.ribbonLight, line: garden.outline, width: line * 0.7)
        }
        TCFlowerPainter.ink(context, TCFlowerPainter.circle(knot, w * 0.026), fill: garden.ribbon, line: garden.outline, width: line)
    }

    // MARK: - 꽃 · 풀

    /// 꽃 한 송이: 활짝(큰 꽃) · 반쯤 핀 꽃 · 봉오리
    private static func drawFlower(
        _ context: GraphicsContext,
        item: PraiseBouquet.Placement,
        at spot: CGPoint,
        width w: CGFloat,
        paints: [GardenFlower: TCFlowerPaint],
        garden: TCGardenPaint,
        line: CGFloat
    ) {
        guard case let .flower(flower, stage) = item.kind, let paint = paints[flower] else { return }
        switch stage {
        case .full:
            TCFlowerPainter.drawHead(context, flower: flower, center: spot, radius: item.size * w, openness: 1,
                                     paint: paint, garden: garden, seed: item.seed, lineWidth: line)
        case .half:
            TCFlowerPainter.drawHead(context, flower: flower, center: spot, radius: item.size * w, openness: 0.6,
                                     paint: paint, garden: garden, seed: item.seed, lineWidth: line)
        case .bud:
            var c = context
            c.translateBy(x: spot.x, y: spot.y)
            c.rotate(by: .degrees(max(-40, min(40, item.angle * 0.6))))
            TCFlowerPainter.drawBud(c, flower: flower, base: .zero, radius: item.size * w, paint: paint,
                                    garden: garden, seed: item.seed, lineWidth: line)
        }
    }

    /// 초록 풀 한 갈래: 묶는 곳에서 tip 까지 줄기, 끝 쪽 length 만큼 잎이 달린다.
    private static func drawGreen(
        _ context: GraphicsContext,
        kind: PraiseBouquet.Green,
        tip: CGPoint,
        length: CGFloat,
        from tie: CGPoint,
        seed: Int,
        garden: TCGardenPaint,
        width w: CGFloat,
        line: CGFloat
    ) {
        let dx = tip.x - tie.x
        let dy = tip.y - tie.y
        let distance = max((dx * dx + dy * dy).squareRoot(), 1)
        let ux = dx / distance
        let uy = dy / distance
        let frond = min(length, distance * 0.85)
        let start = CGPoint(x: tip.x - ux * frond, y: tip.y - uy * frond)
        let heading = atan2(Double(dx), Double(-dy)) * 180 / .pi
        func along(_ t: CGFloat) -> CGPoint { CGPoint(x: start.x + ux * frond * t, y: start.y + uy * frond * t) }

        TCFlowerPainter.drawStem(context, from: tie, to: tip, bend: dx * 0.1, width: max(0.6, w * 0.0055), color: garden.stem,
                                 lineWidth: line * 0.6, outline: garden.outline)

        switch kind {
        case .grass:
            for blade in 0..<3 {
                let spread = Double(blade - 1) * 13 + Double(TCFlowerPainter.noise(blade, seed)) * 5
                TCFlowerPainter.drawPetal(context, at: along(0.05), angle: .degrees(heading + spread),
                                          length: frond * (1.05 - 0.12 * CGFloat(abs(blade - 1))), width: max(1.2, frond * 0.075),
                                          tip: .pointed, seed: seed + blade, base: garden.leaf, light: garden.leafLight,
                                          shade: garden.leafShade, line: garden.outline, detailed: false, lineWidth: line * 0.8)
            }
        case .eucalyptus:
            let coins = 6
            for index in 0..<coins {
                let t = (CGFloat(index) + 0.6) / CGFloat(coins)
                let side: CGFloat = index.isMultiple(of: 2) ? 1 : -1
                let r = frond * 0.12 * (1 - 0.4 * t)
                let base = along(t)
                let center = CGPoint(x: base.x - uy * r * 0.85 * side, y: base.y + ux * r * 0.85 * side)
                TCFlowerPainter.ink(context, TCFlowerPainter.circle(center, r), fill: garden.sage, line: garden.outline,
                                    width: line * 0.8)
            }
        case .fern:
            let pairs = 7
            for index in 0..<pairs {
                let t = (CGFloat(index) + 0.4) / CGFloat(pairs)
                let leafLength = frond * 0.3 * (1 - 0.7 * t)
                for side in [-1.0, 1.0] {
                    TCFlowerPainter.drawPetal(context, at: along(t), angle: .degrees(heading + side * 58),
                                              length: leafLength, width: leafLength * 0.36, tip: .pointed,
                                              seed: seed + index * 2 + Int(side), base: garden.leaf, light: garden.leafLight,
                                              shade: garden.leafShade, line: garden.outline, detailed: false, lineWidth: line * 0.7)
                }
            }
        case .leafSpray:
            for index in 0..<4 {
                let t = 0.2 + 0.22 * CGFloat(index)
                let side = index.isMultiple(of: 2) ? 1.0 : -1.0
                TCFlowerPainter.drawLeaf(context, at: along(t), angle: .degrees(heading + side * 36),
                                         length: frond * 0.42 * (1 - 0.2 * t), width: frond * 0.17,
                                         seed: seed + index, garden: garden, detailed: false, lineWidth: line)
            }
            TCFlowerPainter.drawLeaf(context, at: along(0.82), angle: .degrees(heading), length: frond * 0.3,
                                     width: frond * 0.13, seed: seed + 9, garden: garden, detailed: false, lineWidth: line)
        case .leaf:
            TCFlowerPainter.drawLeaf(context, at: start, angle: .degrees(heading), length: frond * 1.05,
                                     width: frond * 0.44, seed: seed, garden: garden, lineWidth: line)
        }
    }
}
