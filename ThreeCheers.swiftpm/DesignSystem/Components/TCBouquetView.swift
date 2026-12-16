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

/// 꽃다발 그리기: 뒤 포장지 → 잎 → 줄기 → 꽃(위에서 아래 순) → 반짝이 → 앞 포장지 → 리본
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
        let tie = point(PraiseBouquet.tiePoint)
        let bottom = CGPoint(x: w * 0.5, y: h * 0.985)

        // 1) 뒤 포장지: 꽃 뒤로 살짝 보이는 물결 테두리 종이
        var back = Path()
        back.move(to: CGPoint(x: w * 0.5, y: h * 0.9))
        back.addQuadCurve(to: CGPoint(x: w * 0.1, y: h * 0.34), control: CGPoint(x: w * 0.16, y: h * 0.7))
        back.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.2), control: CGPoint(x: w * 0.24, y: h * 0.2))
        back.addQuadCurve(to: CGPoint(x: w * 0.9, y: h * 0.34), control: CGPoint(x: w * 0.76, y: h * 0.2))
        back.addQuadCurve(to: CGPoint(x: w * 0.5, y: h * 0.9), control: CGPoint(x: w * 0.84, y: h * 0.7))
        back.closeSubpath()
        context.fill(back, with: .linearGradient(
            Gradient(colors: [garden.wrap.opacity(0.55), garden.wrapShade.opacity(0.75)]),
            startPoint: CGPoint(x: w * 0.5, y: h * 0.2), endPoint: CGPoint(x: w * 0.5, y: h * 0.9)
        ))
        context.stroke(back, with: .color(garden.wrapShade.opacity(0.6)), lineWidth: max(0.5, w * 0.003))

        // 2) 잎·새싹 (꽃 뒤)
        for item in placements {
            let at = point(item.point)
            switch item.kind {
            case .leaf:
                TCFlowerPainter.drawStem(context, from: tie, to: at, bend: (at.x - tie.x) * 0.15,
                                         width: max(0.8, w * 0.008), color: garden.stem)
                TCFlowerPainter.drawLeaf(context, at: at, angle: .degrees(item.angle), length: item.size * w,
                                         width: item.size * w * 0.42, seed: item.seed, garden: garden)
            case .sprout:
                for side in [-38.0, 38.0] {
                    TCFlowerPainter.drawLeaf(context, at: at, angle: .degrees(item.angle + side), length: item.size * w,
                                             width: item.size * w * 0.5, seed: item.seed + Int(side), garden: garden,
                                             detailed: false)
                }
            case .flower:
                break
            }
        }

        // 3) 꽃 줄기: 묶는 곳으로 모인다
        let flowers = placements.filter { if case .flower = $0.kind { return true } else { return false } }
        for item in flowers {
            let at = point(item.point)
            TCFlowerPainter.drawStem(context, from: CGPoint(x: tie.x + (at.x - tie.x) * 0.04, y: tie.y), to: at,
                                     bend: (at.x - tie.x) * -0.12, width: max(0.8, w * 0.009), color: garden.stem)
        }
        // 묶은 아래 줄기 다발
        // (앞 포장지 고깔 안에 다 숨도록 고깔 끝보다 위에서 끝낸다)
        for offset in [-0.028, -0.009, 0.009, 0.028] {
            TCFlowerPainter.drawStem(context, from: tie, to: CGPoint(x: bottom.x + w * CGFloat(offset), y: h * 0.9),
                                     bend: 0, width: max(0.8, w * 0.01), color: garden.stem)
        }

        // 4) 꽃: 위쪽(뒤)부터 그려 아래쪽(앞) 꽃이 겹쳐 보이게
        for item in flowers.sorted(by: { $0.point.y < $1.point.y }) {
            guard case let .flower(flower) = item.kind, let paint = paints[flower] else { continue }
            TCFlowerPainter.drawHead(context, flower: flower, center: point(item.point), radius: item.size * w,
                                     openness: 1, paint: paint, garden: garden, seed: item.seed)
        }

        // 5) 반짝이
        if !flowers.isEmpty {
            for (index, spot) in [(0.17, 0.2), (0.84, 0.24), (0.1, 0.52), (0.9, 0.5), (0.5, 0.1)].enumerated() {
                context.fill(
                    TCFlowerPainter.sparklePath(center: CGPoint(x: w * spot.0, y: h * spot.1),
                                                size: w * (index.isMultiple(of: 2) ? 0.02 : 0.014)),
                    with: .color(garden.sparkle.opacity(0.9))
                )
            }
        }

        // 6) 앞 포장지: 가운데가 겹친 두 장의 종이 (아래가 모인 고깔)
        let topY = h * 0.6
        var left = Path()
        left.move(to: bottom)
        left.addLine(to: CGPoint(x: w * 0.15, y: topY))
        left.addQuadCurve(to: CGPoint(x: w * 0.56, y: h * 0.67), control: CGPoint(x: w * 0.34, y: h * 0.69))
        left.closeSubpath()
        var right = Path()
        right.move(to: bottom)
        right.addLine(to: CGPoint(x: w * 0.85, y: topY))
        right.addQuadCurve(to: CGPoint(x: w * 0.44, y: h * 0.67), control: CGPoint(x: w * 0.66, y: h * 0.69))
        right.closeSubpath()
        context.fill(left, with: .linearGradient(
            Gradient(colors: [garden.wrap, garden.wrapShade]),
            startPoint: CGPoint(x: w * 0.2, y: topY), endPoint: CGPoint(x: w * 0.5, y: h)
        ))
        context.stroke(left, with: .color(garden.wrapShade), lineWidth: max(0.5, w * 0.003))
        context.fill(right, with: .linearGradient(
            Gradient(colors: [garden.wrapShade.opacity(0.95), garden.wrap]),
            startPoint: CGPoint(x: w * 0.5, y: h), endPoint: CGPoint(x: w * 0.82, y: topY)
        ))
        context.stroke(right, with: .color(garden.wrapShade), lineWidth: max(0.5, w * 0.003))
        // 종이 결
        for x in [0.3, 0.38, 0.62, 0.7] {
            var fold = Path()
            fold.move(to: CGPoint(x: w * CGFloat(x), y: h * 0.66))
            fold.addLine(to: CGPoint(x: w * (0.5 + (CGFloat(x) - 0.5) * 0.25), y: h * 0.93))
            context.stroke(fold, with: .color(garden.wrapShade.opacity(0.45)), lineWidth: max(0.4, w * 0.002))
        }

        // 7) 리본: 고리 두 개 + 꼬리 두 개 + 매듭
        let knot = CGPoint(x: tie.x, y: tie.y + h * 0.02)
        for side in [-1.0, 1.0] {
            TCFlowerPainter.drawPetal(context, at: knot, angle: .degrees(side * 150), length: w * 0.15, width: w * 0.05,
                                      tip: .pointed, seed: 900 + Int(side), base: garden.ribbon, light: garden.ribbonLight,
                                      shade: garden.ribbon, line: garden.ribbon, detailed: false)
            var loop = context
            loop.translateBy(x: knot.x, y: knot.y)
            loop.rotate(by: .degrees(side * -22))
            let rect = CGRect(x: side > 0 ? w * 0.01 : -w * 0.13, y: -w * 0.04, width: w * 0.12, height: w * 0.08)
            let shape = Path(ellipseIn: rect)
            loop.fill(shape, with: .linearGradient(
                Gradient(colors: [garden.ribbonLight, garden.ribbon]),
                startPoint: CGPoint(x: rect.midX, y: rect.minY), endPoint: CGPoint(x: rect.midX, y: rect.maxY)
            ))
            loop.fill(Path(ellipseIn: rect.insetBy(dx: rect.width * 0.3, dy: rect.height * 0.32)),
                      with: .color(garden.ribbon.opacity(0.55)))
        }
        context.fill(TCFlowerPainter.blobPath(radius: w * 0.024, seed: 5).offsetBy(dx: knot.x, dy: knot.y),
                     with: .color(garden.ribbon))
    }
}
