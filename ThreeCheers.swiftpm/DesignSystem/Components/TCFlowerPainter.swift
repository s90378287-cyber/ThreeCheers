import SwiftUI

/// 수채화·구아슈 느낌의 꽃 그림 (SwiftUI `Canvas` 용 벡터 그림, 이모지·그림 파일 없음).
///
/// - 꽃잎: 밑동의 진한 그늘 → 꽃잎색 → 끝의 밝은 물빛 그라데이션, 반투명 두 번째 칠, 밝은 붓자국.
/// - 가장자리: 완벽한 곡선이 아니라 꽃잎마다 정해진 값으로 살짝 울퉁불퉁하다 (매번 같은 모양).
/// - 선: 검은 테두리 없이 꽃잎보다 한 톤 진한 색으로 아주 가늘게, 꽃잎 아래에 옅은 그림자.
/// 결산 정원, 꽃다발, 공유 카드, 홈 화면 위젯이 이 그림을 함께 쓴다.
enum TCFlowerPainter {

    // MARK: - 기본 도형

    /// -1...1 사이의 고정 난수 (같은 입력이면 늘 같은 값)
    static func noise(_ index: Int, _ seed: Int) -> CGFloat {
        let value = sin(Double(index) * 12.9898 + Double(seed) * 78.233) * 43758.5453
        return CGFloat((value - value.rounded(.down)) * 2 - 1)
    }

    /// 꽃잎 끝 모양
    enum Tip {
        /// 둥글고 넓은 끝 (동백·데이지·장미)
        case round
        /// 뾰족한 끝 (해바라기·튤립·봉오리·잎)
        case pointed
        /// 끝이 살짝 갈라진 하트 (벚꽃)
        case notched
        /// 끝에 작은 톱니 (코스모스)
        case toothed
        /// 물결처럼 주름진 끝 (카네이션)
        case ruffled
    }

    private static func profile(_ tip: Tip) -> (a: Double, b: Double) {
        switch tip {
        case .round: return (0.6, 0.32)
        case .pointed: return (0.75, 0.85)
        case .notched: return (0.62, 0.24)
        case .toothed: return (0.7, 0.2)
        case .ruffled: return (0.55, 0.16)
        }
    }

    /// 밑동 (0, 0) 에서 위(-y)로 length 만큼 뻗은 꽃잎. 점을 이은 뒤 중점 곡선으로 부드럽게 만든다.
    static func petalPath(length: CGFloat, width: CGFloat, tip: Tip, seed: Int, wobble: CGFloat = 0.05) -> Path {
        let shape = profile(tip)
        let peak = shape.a / (shape.a + shape.b)
        let norm = pow(peak, shape.a) * pow(1 - peak, shape.b)
        let steps = 12
        func half(_ s: Double) -> CGFloat {
            CGFloat(pow(s, shape.a) * pow(1 - s, shape.b) / norm) * width / 2
        }

        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for k in 1..<steps {
            let s = Double(k) / Double(steps)
            var y = -length * CGFloat(s)
            if tip == .ruffled, s > 0.7 {
                y += length * 0.04 * CGFloat(sin(Double(k) * 2.6 + Double(seed)))
            }
            let w = half(s)
            left.append(CGPoint(x: -w, y: y))
            right.append(CGPoint(x: w, y: y))
        }

        let tipHalf = half(Double(steps - 1) / Double(steps))
        let top: [CGPoint]
        switch tip {
        case .round, .pointed:
            top = [CGPoint(x: 0, y: -length)]
        case .notched:
            top = [CGPoint(x: -tipHalf * 0.5, y: -length * 0.99), CGPoint(x: 0, y: -length * 0.86),
                   CGPoint(x: tipHalf * 0.5, y: -length * 0.99)]
        case .toothed:
            top = [CGPoint(x: -tipHalf * 0.6, y: -length * 0.985), CGPoint(x: -tipHalf * 0.28, y: -length * 0.92),
                   CGPoint(x: 0, y: -length), CGPoint(x: tipHalf * 0.28, y: -length * 0.92),
                   CGPoint(x: tipHalf * 0.6, y: -length * 0.985)]
        case .ruffled:
            top = (0...6).map { j in
                CGPoint(x: -tipHalf + 2 * tipHalf * CGFloat(j) / 6,
                        y: -length * (j.isMultiple(of: 2) ? 0.99 : 0.92))
            }
        }

        var points: [CGPoint] = [CGPoint(x: 0, y: 0)]
        points += left
        points += top
        points += right.reversed()
        for index in points.indices where index > 0 {
            points[index].x += width * wobble * noise(index, seed)
            points[index].y += length * wobble * 0.5 * noise(index + 50, seed)
        }
        return smoothClosed(points)
    }

    /// 살짝 울퉁불퉁한 원 (꽃심·흙·안개)
    static func blobPath(radius: CGFloat, seed: Int, wobble: CGFloat = 0.06, points count: Int = 10) -> Path {
        let points = (0..<count).map { index -> CGPoint in
            let angle = Double(index) / Double(count) * 2 * .pi
            let r = radius * (1 + wobble * noise(index, seed))
            return CGPoint(x: r * CGFloat(cos(angle)), y: r * CGFloat(sin(angle)))
        }
        return smoothClosed(points)
    }

    /// 점들을 중점 2차 곡선으로 이어 닫는다 (모서리가 모두 부드러워진다)
    static func smoothClosed(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard points.count > 2 else { return path }
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
        path.move(to: mid(points[points.count - 1], points[0]))
        for index in points.indices {
            let next = points[(index + 1) % points.count]
            path.addQuadCurve(to: mid(points[index], next), control: points[index])
        }
        path.closeSubpath()
        return path
    }

    static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    /// 네 갈래 반짝이
    static func sparklePath(center: CGPoint, size: CGFloat) -> Path {
        let s = size
        let inner = s * 0.26
        let points = [
            CGPoint(x: 0, y: -s), CGPoint(x: inner, y: -inner), CGPoint(x: s, y: 0), CGPoint(x: inner, y: inner),
            CGPoint(x: 0, y: s), CGPoint(x: -inner, y: inner), CGPoint(x: -s, y: 0), CGPoint(x: -inner, y: -inner),
        ].map { CGPoint(x: $0.x + center.x, y: $0.y + center.y) }
        var path = Path()
        path.addLines(points)
        path.closeSubpath()
        return path
    }

    // MARK: - 꽃잎·잎·줄기

    /// 수채화 꽃잎 한 장. center 에서 angle 방향으로 offset 만큼 떨어진 곳에 밑동을 둔다.
    static func drawPetal(
        _ context: GraphicsContext,
        at center: CGPoint,
        angle: Angle,
        offset: CGFloat = 0,
        length: CGFloat,
        width: CGFloat,
        tip: Tip,
        seed: Int,
        base: Color,
        light: Color,
        shade: Color,
        line: Color,
        detailed: Bool = true
    ) {
        var c = context
        c.translateBy(x: center.x, y: center.y)
        c.rotate(by: angle)
        c.translateBy(x: 0, y: -offset)
        let path = petalPath(length: length, width: width, tip: tip, seed: seed)

        // 0) 꽃잎 아래 옅은 그림자 — 꽃잎이 겹쳐 보이게
        var shadow = c
        shadow.translateBy(x: width * 0.07, y: length * 0.05)
        shadow.fill(path, with: .color(shade.opacity(0.2)))

        // 1) 첫 칠: 밑동 그늘 → 꽃잎색 → 끝의 밝은 물빛
        c.fill(path, with: .linearGradient(
            Gradient(stops: [
                .init(color: shade, location: 0),
                .init(color: base, location: 0.4),
                .init(color: light, location: 1),
            ]),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: -length)
        ))

        if detailed {
            // 2) 두 번째 칠: 한쪽으로 고인 반투명 물감
            var glaze = c
            glaze.translateBy(x: -width * 0.12, y: 0)
            glaze.fill(
                petalPath(length: length * 0.8, width: width * 0.5, tip: .pointed, seed: seed + 7, wobble: 0.09),
                with: .color(shade.opacity(0.17))
            )
            // 3) 밝은 붓자국
            var streak = c
            streak.translateBy(x: width * 0.15, y: -length * 0.3)
            streak.fill(
                petalPath(length: length * 0.52, width: width * 0.2, tip: .pointed, seed: seed + 3, wobble: 0.02),
                with: .color(light.opacity(0.55))
            )
        }

        // 4) 가장자리: 물감이 고인 듯 한 톤 진한 아주 가는 선
        c.stroke(path, with: .color(line.opacity(0.32)), lineWidth: max(0.35, width * 0.035))
    }

    static func drawLeaf(
        _ context: GraphicsContext,
        at base: CGPoint,
        angle: Angle,
        length: CGFloat,
        width: CGFloat,
        seed: Int,
        garden: TCGardenPaint,
        detailed: Bool = true
    ) {
        drawPetal(context, at: base, angle: angle, length: length, width: width, tip: .pointed, seed: seed,
                  base: garden.leaf, light: garden.leafLight, shade: garden.leafShade, line: garden.leafShade,
                  detailed: false)
        guard detailed else { return }
        // 잎맥
        var c = context
        c.translateBy(x: base.x, y: base.y)
        c.rotate(by: angle)
        var vein = Path()
        vein.move(to: CGPoint(x: 0, y: -length * 0.08))
        vein.addQuadCurve(to: CGPoint(x: width * 0.05, y: -length * 0.82), control: CGPoint(x: width * 0.12, y: -length * 0.45))
        c.stroke(vein, with: .color(garden.leafShade.opacity(0.45)), lineWidth: max(0.3, width * 0.06))
    }

    static func drawStem(_ context: GraphicsContext, from start: CGPoint, to end: CGPoint, bend: CGFloat, width: CGFloat, color: Color) {
        var path = Path()
        path.move(to: start)
        let control = CGPoint(x: (start.x + end.x) / 2 + bend, y: (start.y + end.y) / 2)
        path.addQuadCurve(to: end, control: control)
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// 꽃심: 둥근 바탕 + 점점이 찍은 씨앗·꽃가루
    static func drawCenter(
        _ context: GraphicsContext,
        at center: CGPoint,
        radius: CGFloat,
        paint: TCFlowerPaint,
        dots: Int,
        seed: Int
    ) {
        var c = context
        c.translateBy(x: center.x, y: center.y)
        let disc = blobPath(radius: radius, seed: seed, wobble: 0.05)
        c.fill(disc, with: .radialGradient(
            Gradient(stops: [
                .init(color: paint.center, location: 0),
                .init(color: paint.center, location: 0.55),
                .init(color: paint.centerDot.opacity(0.9), location: 1),
            ]),
            center: CGPoint(x: -radius * 0.2, y: -radius * 0.25),
            startRadius: 0,
            endRadius: radius * 1.15
        ))
        for index in 0..<dots {
            let r = radius * 0.82 * CGFloat((Double(index) + 0.5) / Double(dots)).squareRoot()
            let angle = Double(index) * 2.39996
            let point = CGPoint(x: r * CGFloat(cos(angle)), y: r * CGFloat(sin(angle)))
            let size = radius * 0.1 * (0.8 + 0.3 * noise(index, seed))
            c.fill(circle(point, size), with: .color(paint.centerDot.opacity(0.75)))
        }
        // 물빛 하이라이트
        c.fill(circle(CGPoint(x: -radius * 0.3, y: -radius * 0.32), radius * 0.28), with: .color(paint.petalLight.opacity(0.35)))
    }

    // MARK: - 꽃머리 12종 (위에서 내려다본 모양, 튤립·라벤더는 옆모습)

    /// 활짝 핀(또는 조금 핀) 꽃머리. openness 0.6 이면 꽃잎이 조금 짧고 좁다.
    static func drawHead(
        _ context: GraphicsContext,
        flower: GardenFlower,
        center: CGPoint,
        radius r: CGFloat,
        openness: CGFloat = 1,
        paint p: TCFlowerPaint,
        garden: TCGardenPaint,
        seed: Int
    ) {
        let lf = 0.74 + 0.26 * openness
        let wf = 0.84 + 0.16 * openness
        let detailed = r >= 9
        let twist = Double(noise(1, seed)) * 10

        func petal(_ angle: Double, offset: CGFloat, length: CGFloat, width: CGFloat, tip: Tip, index: Int,
                   base: Color? = nil, at point: CGPoint? = nil) {
            drawPetal(context, at: point ?? center, angle: .degrees(angle + twist), offset: offset,
                      length: length, width: width, tip: tip, seed: seed &+ index * 13,
                      base: base ?? p.petal, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: detailed)
        }

        switch flower {
        case .cherry:
            for i in 0..<5 {
                petal(Double(i) * 72, offset: r * 0.06, length: r * 0.95 * lf, width: r * 0.86 * wf, tip: .notched, index: i)
            }
            if detailed {
                for i in 0..<10 {
                    let angle = (Double(i) * 36 + 18 + twist) * .pi / 180
                    let end = CGPoint(x: center.x + r * 0.42 * CGFloat(cos(angle)), y: center.y + r * 0.42 * CGFloat(sin(angle)))
                    drawStem(context, from: center, to: end, bend: 0, width: max(0.3, r * 0.025), color: p.centerDot.opacity(0.6))
                    context.fill(circle(end, r * 0.05), with: .color(p.centerDot.opacity(0.8)))
                }
            }
            drawCenter(context, at: center, radius: r * 0.2, paint: p, dots: detailed ? 6 : 0, seed: seed)

        case .tulip:
            let base = CGPoint(x: center.x, y: center.y + r * 0.62)
            let spread = 12 + 10 * Double(openness)
            // 뒤 꽃잎 → 양옆 → 앞 꽃잎 (위로 모인 컵)
            drawPetal(context, at: base, angle: .degrees(0), length: r * 1.42, width: r * 0.92, tip: .pointed, seed: seed,
                      base: p.petalShade, light: p.petal, shade: p.petalShade, line: p.line, detailed: false)
            drawPetal(context, at: CGPoint(x: base.x - r * 0.1, y: base.y), angle: .degrees(-spread), length: r * 1.38,
                      width: r * 0.86, tip: .pointed, seed: seed + 1,
                      base: p.petal, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: detailed)
            drawPetal(context, at: CGPoint(x: base.x + r * 0.1, y: base.y), angle: .degrees(spread), length: r * 1.38,
                      width: r * 0.86, tip: .pointed, seed: seed + 2,
                      base: p.petal, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: detailed)
            drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.04), angle: .degrees(0), length: r * 1.26,
                      width: r * 0.8, tip: .pointed, seed: seed + 3,
                      base: p.petalAlt, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: detailed)

        case .sunflower:
            for i in 0..<16 {
                petal(Double(i) * 22.5, offset: r * 0.34, length: r * 0.66 * lf, width: r * 0.25 * wf, tip: .pointed,
                      index: i, base: p.petalShade)
            }
            for i in 0..<16 {
                petal(Double(i) * 22.5 + 11.25, offset: r * 0.32, length: r * 0.6 * lf, width: r * 0.24 * wf,
                      tip: .pointed, index: i + 20)
            }
            drawCenter(context, at: center, radius: r * 0.42, paint: p, dots: detailed ? 30 : 10, seed: seed)

        case .daisy:
            for i in 0..<18 {
                petal(Double(i) * 20, offset: r * 0.16, length: r * 0.84 * lf, width: r * 0.21 * wf, tip: .round, index: i)
            }
            drawCenter(context, at: center, radius: r * 0.25, paint: p, dots: detailed ? 12 : 4, seed: seed)

        case .lavender:
            drawStem(context, from: CGPoint(x: center.x, y: center.y + r), to: CGPoint(x: center.x, y: center.y - r * 0.85),
                     bend: r * 0.05, width: max(0.6, r * 0.07), color: garden.stem)
            let tiers = 7
            for t in 0..<tiers {
                let y = center.y + r * 0.86 - CGFloat(t) * (r * 1.62 / CGFloat(tiers - 1))
                let size = 1 - CGFloat(t) * 0.075
                let point = CGPoint(x: center.x, y: y)
                let tone = t.isMultiple(of: 2) ? p.petal : p.petalAlt
                drawPetal(context, at: point, angle: .degrees(-42), length: r * 0.38 * size, width: r * 0.3 * size,
                          tip: .round, seed: seed + t, base: tone, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: false)
                drawPetal(context, at: point, angle: .degrees(42), length: r * 0.38 * size, width: r * 0.3 * size,
                          tip: .round, seed: seed + t + 9, base: tone, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: false)
                drawPetal(context, at: point, angle: .degrees(0), length: r * 0.32 * size, width: r * 0.26 * size,
                          tip: .round, seed: seed + t + 17, base: p.petalShade, light: p.petal, shade: p.petalShade, line: p.line, detailed: false)
            }
            drawPetal(context, at: CGPoint(x: center.x, y: center.y - r * 0.74), angle: .degrees(0), length: r * 0.3,
                      width: r * 0.2, tip: .pointed, seed: seed + 40,
                      base: p.petal, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: false)

        case .cosmos:
            for i in 0..<8 {
                petal(Double(i) * 45, offset: r * 0.08, length: r * 0.95 * lf, width: r * 0.5 * wf, tip: .toothed, index: i)
            }
            drawCenter(context, at: center, radius: r * 0.18, paint: p, dots: detailed ? 8 : 0, seed: seed)

        case .hydrangea:
            let count = detailed ? 14 : 9
            for i in (0..<count).reversed() {
                let distance = r * 0.7 * CGFloat((Double(i) + 0.4) / Double(count)).squareRoot()
                let angle = Double(i) * 2.39996 + Double(seed % 7)
                let point = CGPoint(x: center.x + distance * CGFloat(cos(angle)), y: center.y + distance * CGFloat(sin(angle)))
                let floret = r * 0.27 * (0.92 + 0.1 * noise(i, seed))
                let tone = noise(i + 30, seed) > 0 ? p.petal : p.petalAlt
                for j in 0..<4 {
                    drawPetal(context, at: point, angle: .degrees(45 + Double(j) * 90 + Double(noise(i, seed)) * 20),
                              length: floret, width: floret * 0.95, tip: .round, seed: seed + i * 4 + j,
                              base: tone, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: false)
                }
                context.fill(circle(point, floret * 0.17), with: .color(p.center))
                context.fill(circle(point, floret * 0.08), with: .color(p.centerDot.opacity(0.7)))
            }

        case .zinnia:
            for i in 0..<14 {
                petal(Double(i) * (360.0 / 14), offset: r * 0.3, length: r * 0.66 * lf, width: r * 0.34 * wf,
                      tip: .round, index: i, base: p.petalAlt)
            }
            for i in 0..<12 {
                petal(Double(i) * 30 + 15, offset: r * 0.18, length: r * 0.5 * lf, width: r * 0.3 * wf, tip: .round, index: i + 20)
            }
            for i in 0..<9 {
                petal(Double(i) * 40 + 20, offset: r * 0.08, length: r * 0.32, width: r * 0.26, tip: .round, index: i + 40)
            }
            drawCenter(context, at: center, radius: r * 0.13, paint: p, dots: 0, seed: seed)
            if detailed {
                for i in 0..<7 {
                    let angle = Double(i) / 7 * 2 * .pi
                    let point = CGPoint(x: center.x + r * 0.17 * CGFloat(cos(angle)), y: center.y + r * 0.17 * CGFloat(sin(angle)))
                    context.fill(sparklePath(center: point, size: r * 0.06), with: .color(p.center))
                }
            }

        case .rose:
            for i in 0..<5 {
                petal(Double(i) * 72, offset: r * 0.32, length: r * 0.66 * lf, width: r * 0.82 * wf, tip: .round, index: i)
            }
            for i in 0..<5 {
                petal(Double(i) * 72 + 36, offset: r * 0.18, length: r * 0.55 * lf, width: r * 0.66 * wf, tip: .round, index: i + 10)
            }
            for i in 0..<4 {
                petal(Double(i) * 90 + 18, offset: r * 0.06, length: r * 0.42, width: r * 0.5, tip: .round, index: i + 20,
                      base: p.petalShade)
            }
            var c = context
            c.translateBy(x: center.x, y: center.y)
            c.fill(blobPath(radius: r * 0.22, seed: seed), with: .radialGradient(
                Gradient(colors: [p.center, p.petalShade]),
                center: .zero, startRadius: 0, endRadius: r * 0.24
            ))
            // 나선으로 말린 안쪽 꽃잎
            var spiral = Path()
            for t in 0..<28 {
                let angle = Double(t) * 0.55 + twist / 30
                let distance = r * (0.02 + CGFloat(t) * 0.0072)
                let point = CGPoint(x: distance * CGFloat(cos(angle)), y: distance * CGFloat(sin(angle)))
                if t == 0 { spiral.move(to: point) } else { spiral.addLine(to: point) }
            }
            c.stroke(spiral, with: .color(p.line.opacity(0.55)), style: StrokeStyle(lineWidth: max(0.4, r * 0.045), lineCap: .round, lineJoin: .round))
            c.translateBy(x: -r * 0.025, y: -r * 0.03)
            c.stroke(spiral, with: .color(p.petalLight.opacity(0.45)), style: StrokeStyle(lineWidth: max(0.3, r * 0.025), lineCap: .round, lineJoin: .round))

        case .dandelion:
            var c = context
            c.translateBy(x: center.x, y: center.y)
            c.fill(blobPath(radius: r * 0.92, seed: seed, wobble: 0.04, points: 14), with: .radialGradient(
                Gradient(stops: [
                    .init(color: p.petal.opacity(0.95), location: 0),
                    .init(color: p.petalLight.opacity(0.65), location: 0.6),
                    .init(color: p.petalLight.opacity(0), location: 1),
                ]),
                center: .zero, startRadius: 0, endRadius: r * 0.95
            ))
            let rays = detailed ? 30 : 16
            for i in 0..<rays {
                let angle = (Double(i) * 360 / Double(rays) + Double(noise(i, seed)) * 6) * .pi / 180
                let length = r * (0.74 + 0.1 * noise(i + 9, seed))
                let direction = CGPoint(x: CGFloat(cos(angle)), y: CGFloat(sin(angle)))
                let end = CGPoint(x: direction.x * length, y: direction.y * length)
                var ray = Path()
                ray.move(to: CGPoint(x: direction.x * r * 0.12, y: direction.y * r * 0.12))
                ray.addLine(to: end)
                c.stroke(ray, with: .color(p.line.opacity(0.42)), lineWidth: max(0.4, r * 0.02))
                // 솜털 (끝에서 부채꼴로 퍼진 짧은 선)
                for k in -2...2 {
                    let a = angle + Double(k) * 0.42
                    var fluff = Path()
                    fluff.move(to: end)
                    fluff.addLine(to: CGPoint(x: end.x + r * 0.11 * CGFloat(cos(a)), y: end.y + r * 0.11 * CGFloat(sin(a))))
                    c.stroke(fluff, with: .color(p.petalShade.opacity(0.45)), lineWidth: max(0.3, r * 0.012))
                }
                c.fill(circle(end, max(0.4, r * 0.03)), with: .color(p.petalShade.opacity(0.5)))
            }
            drawCenter(context, at: center, radius: r * 0.13, paint: p, dots: detailed ? 5 : 0, seed: seed)

        case .carnation:
            for i in 0..<11 {
                petal(Double(i) * (360.0 / 11), offset: r * 0.1, length: r * 0.84 * lf, width: r * 0.56 * wf, tip: .ruffled, index: i)
            }
            for i in 0..<9 {
                petal(Double(i) * 40 + 16, offset: r * 0.06, length: r * 0.6 * lf, width: r * 0.48 * wf, tip: .ruffled,
                      index: i + 20, base: p.petalAlt)
            }
            for i in 0..<7 {
                petal(Double(i) * (360.0 / 7) + 30, offset: r * 0.03, length: r * 0.38, width: r * 0.38, tip: .ruffled, index: i + 40)
            }
            context.fill(circle(center, r * 0.08), with: .color(p.petalShade.opacity(0.6)))

        case .camellia:
            for i in 0..<5 {
                petal(Double(i) * 72, offset: r * 0.04, length: r * 0.92 * lf, width: r * 0.98 * wf, tip: .round, index: i)
            }
            for i in 0..<5 {
                petal(Double(i) * 72 + 36, offset: r * 0.03, length: r * 0.56 * lf, width: r * 0.62 * wf, tip: .round,
                      index: i + 10, base: p.petalAlt)
            }
            drawCenter(context, at: center, radius: r * 0.24, paint: p, dots: detailed ? 16 : 6, seed: seed)

        case .freesia, .forgetMeNot, .lilyOfTheValley, .magnolia, .babysBreath, .forsythia,
             .anemone, .peony, .lotus, .morningGlory, .plumBlossom, .canola:
            drawMoreHead(context, flower: flower, center: center, radius: r, openness: openness, paint: p,
                         garden: garden, seed: seed)
        }
    }

    /// 꽃봉오리 (기록 1개). base 는 봉오리 밑동, r 은 봉오리 크기.
    static func drawBud(
        _ context: GraphicsContext,
        flower: GardenFlower,
        base: CGPoint,
        radius r: CGFloat,
        paint p: TCFlowerPaint,
        garden: TCGardenPaint,
        seed: Int
    ) {
        if flower == .lavender {
            for t in 0..<4 {
                let point = CGPoint(x: base.x, y: base.y - CGFloat(t) * r * 0.5)
                let size = 1 - CGFloat(t) * 0.12
                for side in [-30.0, 30.0] {
                    drawPetal(context, at: point, angle: .degrees(side), length: r * 0.6 * size, width: r * 0.42 * size,
                              tip: .round, seed: seed + t, base: p.bud, light: p.petalLight, shade: p.petalShade,
                              line: p.line, detailed: false)
                }
            }
            return
        }
        drawPetal(context, at: base, angle: .degrees(0), length: r * 1.6, width: r * 1.06, tip: .pointed, seed: seed,
                  base: p.bud, light: p.petalLight, shade: p.petalShade, line: p.line, detailed: r >= 6)
        drawPetal(context, at: CGPoint(x: base.x + r * 0.08, y: base.y), angle: .degrees(9), length: r * 1.36, width: r * 0.52,
                  tip: .pointed, seed: seed + 5, base: p.petal, light: p.petalLight, shade: p.petalShade, line: p.line,
                  detailed: false)
        // 꽃받침
        for side in [-32.0, 32.0] {
            drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.05), angle: .degrees(side), length: r * 0.72,
                      width: r * 0.36, tip: .pointed, seed: seed + Int(side),
                      base: garden.leaf, light: garden.leafLight, shade: garden.leafShade, line: garden.leafShade, detailed: false)
        }
    }

    // MARK: - 정원 칸

    /// 정원 한 칸의 식물. 기록 0개면 흙·새싹·잔디, 1개 봉오리, 2개 조금 핀 꽃, 3개+ 활짝 핀 꽃과 반짝이.
    static func drawPlot(
        _ context: GraphicsContext,
        size: CGSize,
        flower: GardenFlower,
        look: GardenPlantLook,
        isFuture: Bool,
        seed: Int,
        paint: TCFlowerPaint,
        garden: TCGardenPaint
    ) {
        let unit = size.height / 40
        let groundY = size.height - 3 * unit
        let cx = size.width / 2

        // 흙: 배경보다 살짝 진한 작은 둔덕
        var ground = context
        ground.opacity = isFuture ? 0.45 : 1
        let moundWidth = min(size.width * 0.62, 26 * unit)
        ground.fill(
            Path(ellipseIn: CGRect(x: cx - moundWidth / 2, y: groundY - 2.6 * unit, width: moundWidth, height: 5.2 * unit)),
            with: .linearGradient(Gradient(colors: [garden.soil, garden.soilShade]),
                                  startPoint: CGPoint(x: cx, y: groundY - 2.6 * unit),
                                  endPoint: CGPoint(x: cx, y: groundY + 2.6 * unit))
        )

        guard look.bloom.hasFlower else {
            if isFuture { return }
            switch abs(seed) % 3 {
            case 0:
                // 새싹: 짧은 줄기 + 떡잎 두 장
                drawStem(context, from: CGPoint(x: cx, y: groundY - 1 * unit), to: CGPoint(x: cx, y: groundY - 7 * unit),
                         bend: 0.6 * unit, width: 1.1 * unit, color: garden.stem.opacity(0.85))
                drawLeaf(context, at: CGPoint(x: cx, y: groundY - 6.6 * unit), angle: .degrees(-58), length: 6 * unit,
                         width: 3.6 * unit, seed: seed, garden: garden, detailed: false)
                drawLeaf(context, at: CGPoint(x: cx, y: groundY - 6.6 * unit), angle: .degrees(58), length: 6 * unit,
                         width: 3.6 * unit, seed: seed + 1, garden: garden, detailed: false)
            case 1:
                // 잔디 세 포기
                let blades: [(angle: Double, x: CGFloat, length: CGFloat)] = [
                    (-13, 3.6 * unit, 7 * unit), (0, 0, 10 * unit), (13, -3.6 * unit, 7.5 * unit),
                ]
                for (index, blade) in blades.enumerated() {
                    drawLeaf(context, at: CGPoint(x: cx - blade.x, y: groundY - 0.5 * unit), angle: .degrees(blade.angle),
                             length: blade.length, width: 2.4 * unit, seed: seed + index, garden: garden, detailed: false)
                }
            default:
                // 잔디 두 포기 + 작은 조약돌
                drawLeaf(context, at: CGPoint(x: cx - 2.5 * unit, y: groundY - 0.5 * unit), angle: .degrees(-12),
                         length: 8 * unit, width: 2.4 * unit, seed: seed, garden: garden, detailed: false)
                drawLeaf(context, at: CGPoint(x: cx + 1 * unit, y: groundY - 0.5 * unit), angle: .degrees(10),
                         length: 6 * unit, width: 2.2 * unit, seed: seed + 1, garden: garden, detailed: false)
                context.fill(Path(ellipseIn: CGRect(x: cx + 3.5 * unit, y: groundY - 2.2 * unit, width: 3.4 * unit, height: 2.4 * unit)),
                             with: .color(garden.soilShade))
            }
            return
        }

        let stemWidth = max(0.8, 1.3 * unit)

        if look.bloom == .bud {
            let budBase = CGPoint(x: cx, y: groundY - 11 * unit)
            drawStem(context, from: CGPoint(x: cx, y: groundY), to: budBase, bend: 1 * unit, width: stemWidth, color: garden.stem)
            drawLeaf(context, at: CGPoint(x: cx + 0.3 * unit, y: groundY - 4.5 * unit), angle: .degrees(55), length: 7 * unit,
                     width: 3.6 * unit, seed: seed, garden: garden, detailed: false)
            drawBud(context, flower: flower, base: budBase, radius: look.headRadius * unit, paint: paint, garden: garden, seed: seed)
            return
        }

        let r = look.headRadius * unit
        let stemLength = max(5 * unit, min(10 * unit, groundY - 2 * r - 1 * unit))
        let head = CGPoint(x: cx, y: groundY - stemLength - r)

        // 곁들여 핀 작은 꽃 (4개 이상)
        if look.companions > 0 {
            let sides: [CGFloat] = look.companions >= 2 ? [-1, 1] : [-1]
            for (index, side) in sides.enumerated() {
                let small = 5.2 * unit
                let point = CGPoint(x: cx + side * (r * 0.72 + small * 0.55), y: groundY - 5 * unit - small)
                drawStem(context, from: CGPoint(x: cx, y: groundY), to: point, bend: side * 1.5 * unit,
                         width: stemWidth * 0.8, color: garden.stem)
                drawHead(context, flower: flower, center: point, radius: small, openness: 0.9, paint: paint,
                         garden: garden, seed: seed + 100 + index)
            }
        }

        drawStem(context, from: CGPoint(x: cx, y: groundY), to: CGPoint(x: cx, y: head.y + r * 0.4), bend: 1 * unit,
                 width: stemWidth, color: garden.stem)
        drawLeaf(context, at: CGPoint(x: cx + 0.3 * unit, y: groundY - 3.5 * unit), angle: .degrees(58),
                 length: 7.5 * unit, width: 3.8 * unit, seed: seed, garden: garden, detailed: false)
        if look.bloom == .full {
            drawLeaf(context, at: CGPoint(x: cx - 0.3 * unit, y: groundY - 2.5 * unit), angle: .degrees(-62),
                     length: 6.5 * unit, width: 3.4 * unit, seed: seed + 1, garden: garden, detailed: false)
        }

        drawHead(context, flower: flower, center: head, radius: r, openness: look.openness, paint: paint,
                 garden: garden, seed: seed)

        // 반짝이 (3개 이상)
        let spots: [(Double, CGFloat)] = [(-40, 3.2), (200, 2.6), (-150, 2.2)]
        for (angle, sparkle) in spots.prefix(look.sparkles) {
            let radians = angle * .pi / 180
            let point = CGPoint(x: head.x + (r + 2.5 * unit) * CGFloat(cos(radians)),
                                y: head.y + (r + 1 * unit) * CGFloat(sin(radians)))
            context.fill(sparklePath(center: point, size: sparkle * unit), with: .color(garden.sparkle))
        }
    }
}
