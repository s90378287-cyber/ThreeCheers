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
/// 안쪽 뒷면 크라프트지 → ① 뒷단 초록 풀 → 줄기 → 앞 크라프트지 두 겹(허리에서 X 교차 · 아래 사다리꼴)
/// → ① 뒷단 큰 꽃 → ② 중간단 메인 꽃 → ③ 앞단 봉오리 · 작은 잎 · 새싹 → 반짝이 → 얇은 두 고리 리본.
/// 포장지는 꽃들 아래(줄기 쪽)에서 낮게 감싸 꽃 머리와 잎이 위로 다 보이고, 색은 테마와 상관없이 크라프트지.
/// 리본 색만 테마를 따른다.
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
        // 꽃·잎·포장지·리본이 모두 같은 굵은 외곽선
        let line = max(0.8, w * 0.0052)

        // 1) 안쪽 뒷면 종이: 꽃 아래(줄기 쪽)에서 낮게 감싸고, 양옆만 꽃 뒤로 살짝 보인다
        TCFlowerPainter.ink(context, scaled(innerPaper, w: w, h: h), fill: garden.wrapShade, line: garden.outline, width: line)

        let flowers = placements.filter(\.isFlower)

        // 2) ① 뒷단 초록 풀 (줄기와 함께)
        for item in placements where item.layer == 0 {
            if case let .green(kind) = item.kind {
                drawGreen(context, kind: kind, tip: point(item.point), length: item.size * w, from: tie, seed: item.seed,
                          garden: garden, width: w, line: line)
            }
        }

        // 3) 꽃 줄기: 묶는 곳으로 모인다 → 묶은 아래 줄기 다발은 포장지 아래로 끝단이 가지런히 살짝 보인다
        for item in flowers {
            let end = point(item.point)
            TCFlowerPainter.drawStem(context, from: CGPoint(x: tie.x + (end.x - tie.x) * 0.04, y: tie.y), to: end,
                                     bend: (end.x - tie.x) * -0.12, width: max(0.8, w * 0.008), color: garden.stem,
                                     lineWidth: line * 0.6, outline: garden.outline)
        }
        for (index, offset) in stemEnds.enumerated() {
            TCFlowerPainter.drawStem(context, from: tie, to: at(0.5 + offset, index.isMultiple(of: 2) ? 0.968 : 0.958),
                                     bend: 0, width: max(0.8, w * 0.0095), color: garden.stem, lineWidth: line * 0.6,
                                     outline: garden.outline)
        }

        // 4) 앞 크라프트지 두 겹: 허리에서 X 로 교차해 아래로 사다리꼴 치마처럼 퍼진다 (왼쪽 장 위에 오른쪽 장)
        drawFrontSheet(context, mirrored: false, w: w, h: h, garden: garden, line: line)
        drawFrontSheet(context, mirrored: true, w: w, h: h, garden: garden, line: line)

        // 5) ① 뒷단 큰 꽃 → ② 중간단 메인 꽃 (포장지 윗선 위로 꽃 머리가 다 보인다.
        //    각 단에서 위쪽부터 그려 아래 꽃이 앞에 겹친다)
        for layer in [0, 1] {
            for item in flowers.filter({ $0.layer == layer }).sorted(by: { $0.point.y < $1.point.y }) {
                drawFlower(context, item: item, at: point(item.point), width: w, paints: paints, garden: garden, line: line)
            }
        }

        // 6) ③ 앞단: 봉오리 · 작은 잎 · 새싹 (포장지 윗선에 걸쳐 앞에 보인다)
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

        // 8) 얇은 두 고리 리본: 허리 폭에 맞춘 작은 나비 + 사다리꼴 위로 곡선을 그리며 내려오는 끝 두 가닥
        drawRibbon(context, knot: CGPoint(x: tie.x, y: h * waistY), w: w, h: h, garden: garden, line: line)
    }

    // MARK: - 크라프트지 · 리본

    /// 허리 높이 (묶는 곳). `PraiseBouquet.tiePoint` 와 거의 같은 높이.
    private static let waistY: CGFloat = 0.735
    /// 포장지 아래로 보이는 줄기 끝단 (가운데에서 떨어진 x)
    private static let stemEnds: [CGFloat] = [-0.05, -0.03, -0.01, 0.01, 0.03, 0.05]

    /// 0…1 좌표 경로를 그림 크기로 늘린다
    private static func scaled(_ path: Path, w: CGFloat, h: CGFloat) -> Path {
        path.applying(CGAffineTransform(scaleX: w, y: h))
    }

    /// 안쪽 뒷면 종이 (0…1 좌표): 위가 둥근 그릇 모양, 아래는 허리로 모인다. 뾰족한 모서리 없음.
    /// 앞 두 겹보다 조금 넓어 양옆 위로 옅게 겹쳐 보인다.
    static var innerPaper: Path {
        var path = Path()
        path.move(to: CGPoint(x: 0.5, y: waistY))
        path.addQuadCurve(to: CGPoint(x: 0.185, y: 0.585), control: CGPoint(x: 0.28, y: 0.69))
        path.addQuadCurve(to: CGPoint(x: 0.25, y: 0.53), control: CGPoint(x: 0.175, y: 0.535))
        path.addQuadCurve(to: CGPoint(x: 0.75, y: 0.53), control: CGPoint(x: 0.5, y: 0.5))
        path.addQuadCurve(to: CGPoint(x: 0.815, y: 0.585), control: CGPoint(x: 0.825, y: 0.535))
        path.addQuadCurve(to: CGPoint(x: 0.5, y: waistY), control: CGPoint(x: 0.72, y: 0.69))
        path.closeSubpath()
        return path
    }

    /// 앞 크라프트지 한 장 (0…1 좌표, 왼쪽 장): 왼쪽 위 둥근 깃 → 안쪽 윗선이 허리로 비스듬히 내려가 오른쪽으로 건너가고 →
    /// 오른쪽 아래 사다리꼴 치마. 오른쪽 장은 좌우를 뒤집은 같은 모양이라 두 장이 허리에서 대칭으로 교차하고,
    /// 두 장 윗선 사이(V 자)로 묶인 줄기가 보인다.
    static var frontSheet: Path {
        var path = Path()
        path.move(to: CGPoint(x: 0.255, y: 0.565))
        // 안쪽 윗선: 꽃 아래(줄기 쪽)에서 허리로 비스듬히 내려간다
        path.addQuadCurve(to: CGPoint(x: 0.548, y: 0.738), control: CGPoint(x: 0.43, y: 0.6))
        // 아래로 사다리꼴 치마처럼 퍼진다
        path.addQuadCurve(to: CGPoint(x: 0.69, y: 0.905), control: CGPoint(x: 0.58, y: 0.82))
        // 치마 끝은 둥글게
        path.addQuadCurve(to: CGPoint(x: 0.64, y: 0.94), control: CGPoint(x: 0.7, y: 0.935))
        path.addQuadCurve(to: CGPoint(x: 0.445, y: 0.93), control: CGPoint(x: 0.54, y: 0.95))
        // 치마 안쪽 선을 따라 허리로 잘록하게 모였다가
        path.addQuadCurve(to: CGPoint(x: 0.47, y: 0.745), control: CGPoint(x: 0.45, y: 0.83))
        // 바깥 옆선: 둥글게 부풀어 위로 (뾰족하게 튀어나오지 않는다)
        path.addQuadCurve(to: CGPoint(x: 0.215, y: 0.6), control: CGPoint(x: 0.3, y: 0.72))
        path.addQuadCurve(to: CGPoint(x: 0.255, y: 0.565), control: CGPoint(x: 0.205, y: 0.565))
        path.closeSubpath()
        return path
    }

    /// 치마 끝에서 살짝 말려 보이는 안쪽 면 (0…1 좌표, 왼쪽 장)
    static var sheetHem: Path {
        var path = Path()
        path.move(to: CGPoint(x: 0.69, y: 0.905))
        path.addQuadCurve(to: CGPoint(x: 0.64, y: 0.94), control: CGPoint(x: 0.7, y: 0.935))
        path.addQuadCurve(to: CGPoint(x: 0.575, y: 0.943), control: CGPoint(x: 0.605, y: 0.948))
        path.addQuadCurve(to: CGPoint(x: 0.69, y: 0.905), control: CGPoint(x: 0.65, y: 0.918))
        path.closeSubpath()
        return path
    }

    private static func drawFrontSheet(_ context: GraphicsContext, mirrored: Bool, w: CGFloat, h: CGFloat,
                                       garden: TCGardenPaint, line: CGFloat) {
        // 왼쪽 장을 그대로, 오른쪽 장은 x 를 뒤집어 같은 모양으로 (좌우 대칭 교차)
        let flip = mirrored
            ? CGAffineTransform(a: -w, b: 0, c: 0, d: h, tx: w, ty: 0)
            : CGAffineTransform(scaleX: w, y: h)
        TCFlowerPainter.ink(context, frontSheet.applying(flip), fill: garden.wrap, line: garden.outline, width: line)
        TCFlowerPainter.ink(context, sheetHem.applying(flip), fill: garden.wrapShade, line: garden.outline, width: line * 0.8)
        // 종이 결: 허리에서 치마 쪽으로 가는 주름 한 줄
        var crease = Path()
        crease.move(to: CGPoint(x: 0.52, y: 0.77))
        crease.addQuadCurve(to: CGPoint(x: 0.615, y: 0.905), control: CGPoint(x: 0.54, y: 0.85))
        TCFlowerPainter.pen(context, crease.applying(flip), color: garden.outline.opacity(0.3), width: line * 0.6)
    }

    /// 얇은 리본: 두 고리 + 매듭 + 끝 두 가닥. 띠 굵기는 외곽선 몇 배 정도로 얇게.
    private static func drawRibbon(_ context: GraphicsContext, knot: CGPoint, w: CGFloat, h: CGFloat,
                                   garden: TCGardenPaint, line: CGFloat) {
        let band = max(1.6, w * 0.013)
        // 끝 두 가닥: 매듭에서 치마 위로 S 곡선을 그리며 내려온다 (끝은 V 로 자른다)
        for side in [-1.0, 1.0] as [CGFloat] {
            let end = CGPoint(x: knot.x + side * w * 0.075, y: h * 0.875)
            let control1 = CGPoint(x: knot.x + side * w * 0.005, y: knot.y + h * 0.06)
            let control2 = CGPoint(x: knot.x + side * w * 0.085, y: knot.y + h * 0.075)
            TCFlowerPainter.ink(context, ribbonTail(from: knot, control1, control2, to: end, half: band * 0.62),
                                fill: garden.ribbon, line: garden.outline, width: line * 0.85)
        }
        // 두 고리: 허리 폭에 맞춘 작은 물방울 고리 (띠로 그려 고리 안은 종이가 보인다)
        for side in [-1.0, 1.0] as [CGFloat] {
            let length = w * 0.078
            let lift = w * 0.032
            let tip = CGPoint(x: knot.x + side * length, y: knot.y - lift * 0.35)
            var loop = Path()
            loop.move(to: knot)
            loop.addCurve(to: tip, control1: CGPoint(x: knot.x + side * length * 0.3, y: knot.y - lift * 1.15),
                          control2: CGPoint(x: tip.x - side * length * 0.05, y: tip.y - lift * 0.95))
            loop.addCurve(to: knot, control1: CGPoint(x: tip.x + side * length * 0.06, y: tip.y + lift * 0.9),
                          control2: CGPoint(x: knot.x + side * length * 0.35, y: knot.y + lift * 0.55))
            let style = StrokeStyle(lineWidth: band + line * 2, lineCap: .round, lineJoin: .round)
            context.stroke(loop, with: .color(garden.outline), style: style)
            context.stroke(loop, with: .color(garden.ribbon), style: StrokeStyle(lineWidth: band, lineCap: .round, lineJoin: .round))
        }
        // 매듭: 작은 둥근 매듭 + 하이라이트 하나
        let knotRect = CGRect(x: knot.x - band * 1.15, y: knot.y - band * 1.05, width: band * 2.3, height: band * 2.1)
        TCFlowerPainter.ink(context, Path(roundedRect: knotRect, cornerRadius: band * 0.8), fill: garden.ribbon,
                            line: garden.outline, width: line)
        context.fill(TCFlowerPainter.circle(CGPoint(x: knot.x - band * 0.35, y: knot.y - band * 0.35), band * 0.32),
                     with: .color(garden.ribbonLight))
    }

    /// 리본 끝 한 가닥: 3차 곡선을 따라 half 만큼 양옆으로 넓힌 띠, 끝은 V 자로 파인다.
    private static func ribbonTail(from start: CGPoint, _ c1: CGPoint, _ c2: CGPoint, to end: CGPoint, half: CGFloat) -> Path {
        func at(_ t: CGFloat) -> CGPoint {
            let u = 1 - t
            let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
            return CGPoint(x: a * start.x + b * c1.x + c * c2.x + d * end.x,
                           y: a * start.y + b * c1.y + c * c2.y + d * end.y)
        }
        let steps = 14
        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for step in 0...steps {
            let t = CGFloat(step) / CGFloat(steps)
            let p = at(t)
            let q = at(min(1, t + 0.02))
            let o = at(max(0, t - 0.02))
            let dx = q.x - o.x
            let dy = q.y - o.y
            let length = max((dx * dx + dy * dy).squareRoot(), 0.0001)
            let nx = -dy / length * half
            let ny = dx / length * half
            left.append(CGPoint(x: p.x + nx, y: p.y + ny))
            right.append(CGPoint(x: p.x - nx, y: p.y - ny))
        }
        // V 자 끝: 가운데 점을 안쪽으로 당긴다
        let tail = at(1)
        let before = at(0.97)
        let dx = tail.x - before.x
        let dy = tail.y - before.y
        let length = max((dx * dx + dy * dy).squareRoot(), 0.0001)
        let notch = CGPoint(x: tail.x - dx / length * half * 1.3, y: tail.y - dy / length * half * 1.3)
        var path = Path()
        path.move(to: left[0])
        for p in left.dropFirst() { path.addLine(to: p) }
        path.addLine(to: notch)
        for p in right.reversed() { path.addLine(to: p) }
        path.closeSubpath()
        return path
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
