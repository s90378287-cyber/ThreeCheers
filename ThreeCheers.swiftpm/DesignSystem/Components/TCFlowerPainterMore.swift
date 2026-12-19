import SwiftUI

// 꽃머리 새 12종 (프리지아 · 물망초 · 은방울꽃 · 목련 · 안개꽃 · 개나리 · 아네모네 · 작약 · 연꽃 · 나팔꽃 · 매화 · 유채꽃).
// 처음 12종과 같은 굵은 선 카툰 붓(ink · drawPetal · drawDisc · drawFace)으로, center 를 가운데로 반지름 r 안에 그린다.
// openness 0.6 이면 꽃잎이 조금 짧고 좁다 (기록 2개 · 반쯤 핀 꽃). 모두 얼굴이 있다.
extension TCFlowerPainter {
    static func drawMoreHead(
        _ context: GraphicsContext,
        flower: GardenFlower,
        center: CGPoint,
        radius r: CGFloat,
        openness: CGFloat,
        paint p: TCFlowerPaint,
        garden: TCGardenPaint,
        seed: Int,
        lineWidth lw: CGFloat
    ) {
        let lf = 0.78 + 0.22 * openness
        let wf = 0.86 + 0.14 * openness
        let twist = Double(noise(1, seed)) * 6

        func at(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: center.x + dx * r, y: center.y + dy * r) }
        func ring(_ count: Int, around point: CGPoint? = nil, start: Double = 0, offset: CGFloat, length: CGFloat, width: CGFloat,
                  tip: Tip, color: Color, alternate: Color? = nil) {
            for i in 0..<count {
                let tone = (alternate != nil && !i.isMultiple(of: 2)) ? alternate! : color
                drawPetal(context, at: point ?? center, angle: .degrees(start + twist + Double(i) * 360 / Double(count)),
                          offset: offset, length: length, width: width, tip: tip, seed: seed &+ i * 13, base: tone,
                          light: p.petalLight, shade: p.petalShade, line: p.line, detailed: false, lineWidth: lw)
            }
        }
        func faceDisc(_ radius: CGFloat, fill: Color? = nil, at point: CGPoint? = nil) {
            let spot = point ?? center
            drawDisc(context, at: spot, radius: radius, fill: fill ?? p.center, paint: p, lineWidth: lw)
            drawFace(context, flower: flower, at: spot, size: radius, paint: p, lineWidth: lw)
        }
        func curve(_ start: CGPoint, _ control: CGPoint, _ end: CGPoint) -> (Path, (CGFloat) -> CGPoint) {
            var path = Path()
            path.move(to: start)
            path.addQuadCurve(to: end, control: control)
            return (path, { t in
                let a = (1 - t) * (1 - t)
                let b = 2 * (1 - t) * t
                let c = t * t
                return CGPoint(x: a * start.x + b * control.x + c * end.x, y: a * start.y + b * control.y + c * end.y)
            })
        }
        /// 위로 벌어진 작은 종(깔때기) 모양 꽃: 둥근 세 갈래 위 끝 + 둥근 밑
        func bell(_ point: CGPoint, size s: CGFloat, tilt: Double, color: Color) -> Path {
            func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                let angle = tilt * .pi / 180
                let rx = x * CGFloat(cos(angle)) - y * CGFloat(sin(angle))
                let ry = x * CGFloat(sin(angle)) + y * CGFloat(cos(angle))
                return CGPoint(x: point.x + rx * s, y: point.y + ry * s)
            }
            var path = Path()
            path.move(to: q(-0.86, -0.5))
            path.addCurve(to: q(0, 0.9), control1: q(-0.92, 0.2), control2: q(-0.5, 0.9))
            path.addCurve(to: q(0.86, -0.5), control1: q(0.5, 0.9), control2: q(0.92, 0.2))
            path.addQuadCurve(to: q(0.32, -0.46), control: q(0.62, -0.86))
            path.addQuadCurve(to: q(-0.32, -0.46), control: q(0, -1.0))
            path.addQuadCurve(to: q(-0.86, -0.5), control: q(-0.62, -0.86))
            path.closeSubpath()
            return path
        }

        switch flower {
        case .freesia:
            // 활처럼 휜 꽃대에 노란 종 모양 꽃 여러 송이 (가장 큰 송이에 얼굴, 끝은 봉오리)
            let (stalk, on) = curve(at(-0.15, 0.95), at(0.05, -0.55), at(0.95, -0.72))
            pen(context, stalk, color: p.line, width: max(0.6, r * 0.07) + lw * 2)
            pen(context, stalk, color: garden.stem, width: max(0.6, r * 0.07))
            let tip = on(1)
            ink(context, Path(ellipseIn: CGRect(x: tip.x - r * 0.13, y: tip.y - r * 0.1, width: r * 0.26, height: r * 0.2)),
                fill: p.bud, line: p.line, width: lw)
            let second = on(0.72)
            ink(context, bell(CGPoint(x: second.x, y: second.y - r * 0.12), size: r * 0.3 * (0.85 + 0.15 * lf), tilt: 16, color: p.petalAlt),
                fill: p.petalAlt, line: p.line, width: lw)
            let main = at(-0.18, 0.04)
            let size = r * 0.66 * (0.88 + 0.12 * lf)
            ink(context, bell(main, size: size, tilt: -6, color: p.petal), fill: p.petal, line: p.line, width: lw)
            drawHighlight(context, at: CGPoint(x: main.x - size * 0.52, y: main.y - size * 0.05), size: size * 0.13, color: p.petalLight)
            drawFace(context, flower: flower, at: CGPoint(x: main.x, y: main.y + size * 0.18), size: size * 0.66, paint: p, lineWidth: lw)

        case .forgetMeNot:
            // 하늘색 다섯 잎 꽃 + 뒤에 작은 꽃 두 송이
            for (index, spot) in [(-0.62, -0.58, 0.34), (0.66, -0.5, 0.3)].enumerated() {
                let point = at(CGFloat(spot.0), CGFloat(spot.1))
                drawFloret(context, at: point, size: r * CGFloat(spot.2), petals: 5, color: index == 0 ? p.petalAlt : p.petal,
                           center: p.center, paint: p, lineWidth: lw * 0.9, angle: Double(index) * 20 + twist)
            }
            ring(5, start: -90, offset: r * 0.14, length: r * 0.6 * lf, width: r * 0.66 * wf, tip: .round, color: p.petal)
            faceDisc(r * 0.38)

        case .lilyOfTheValley:
            // 넓은 잎 뒤로, 굽은 꽃대에 하얀 종이 대롱대롱 (가장 큰 종에 얼굴)
            drawLeaf(context, at: at(-0.15, 0.95), angle: .degrees(-26), length: r * 1.3, width: r * 0.56, seed: seed,
                     garden: garden, detailed: r >= 12, lineWidth: lw)
            let (stalk, on) = curve(at(0.02, 0.95), at(-0.1, -1.05), at(0.92, -0.6))
            pen(context, stalk, color: p.line, width: max(0.6, r * 0.06) + lw * 2)
            pen(context, stalk, color: garden.stem, width: max(0.6, r * 0.06))
            let hangs: [(CGFloat, CGFloat)] = [(0.96, 0.22), (0.76, 0.3), (0.46, 0.52)]
            for (index, hang) in hangs.enumerated() {
                let top = on(hang.0)
                let s = r * hang.1 * (index == 2 ? (0.9 + 0.1 * lf) : 1)
                let body = CGPoint(x: top.x, y: top.y + s * 1.25)
                var stem = Path()
                stem.move(to: top)
                stem.addLine(to: CGPoint(x: body.x, y: body.y - s * 0.7))
                pen(context, stem, color: p.line, width: lw * 0.9)
                // 종: 둥근 머리 + 아래 물결 테두리
                var shape = Path()
                shape.move(to: CGPoint(x: body.x - s * 0.95, y: body.y + s * 0.55))
                shape.addCurve(to: CGPoint(x: body.x + s * 0.95, y: body.y + s * 0.55),
                               control1: CGPoint(x: body.x - s * 1.05, y: body.y - s * 1.1),
                               control2: CGPoint(x: body.x + s * 1.05, y: body.y - s * 1.1))
                for k in 0..<3 {
                    let x0 = body.x + s * 0.95 - CGFloat(k) * s * 0.633
                    shape.addQuadCurve(to: CGPoint(x: x0 - s * 0.633, y: body.y + s * 0.55),
                                       control: CGPoint(x: x0 - s * 0.317, y: body.y + s * 0.95))
                }
                shape.closeSubpath()
                ink(context, shape, fill: p.petal, line: p.line, width: lw)
                if index == 2 {
                    drawHighlight(context, at: CGPoint(x: body.x - s * 0.5, y: body.y - s * 0.4), size: s * 0.16, color: p.petalAlt)
                    drawFace(context, flower: flower, at: CGPoint(x: body.x, y: body.y + s * 0.02), size: s * 0.78, paint: p, lineWidth: lw)
                }
            }

        case .magnolia:
            // 크림색 도톰한 컵: 뒤 분홍 꽃잎 → 양옆 크림 꽃잎 → 앞 꽃잎에 얼굴
            let base = at(0, 0.82)
            let spread = 22 + 16 * Double(openness)
            for side in [-1.0, 1.0] {
                drawPetal(context, at: base, angle: .degrees(side * spread * 1.45), length: r * 1.32, width: r * 0.66, tip: .round,
                          seed: seed, base: p.petalShade, light: p.petalLight, shade: p.petalShade, line: p.line,
                          detailed: false, lineWidth: lw)
            }
            for side in [-1.0, 1.0] {
                drawPetal(context, at: base, angle: .degrees(side * spread * 0.62), length: r * 1.5, width: r * 0.8, tip: .round,
                          seed: seed + 2, base: p.petalAlt, light: p.petalLight, shade: p.petalShade, line: p.line,
                          detailed: false, lineWidth: lw)
            }
            drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.04), angle: .degrees(0), length: r * 1.34, width: r * 1.04,
                      tip: .round, seed: seed + 4, base: p.petal, light: p.petalLight, shade: p.petalShade, line: p.line,
                      detailed: false, lineWidth: lw)
            drawHighlight(context, at: at(-0.26, -0.18), size: r * 0.08, color: Color.white)
            drawFace(context, flower: flower, at: at(0, 0.18), size: r * 0.46, paint: p, lineWidth: lw)

        case .babysBreath:
            // 동글동글 작은 하얀 꽃 뭉치들 (가운데 큰 송이에 얼굴)
            let puffs: [(CGFloat, CGFloat, CGFloat)] = [(-0.62, -0.42, 0.3), (0.6, -0.46, 0.3), (0, -0.72, 0.28),
                                                        (-0.72, 0.22, 0.27), (0.72, 0.2, 0.27), (-0.32, 0.66, 0.24), (0.34, 0.66, 0.24)]
            for (index, puff) in puffs.enumerated() where r >= 9 || index < 5 {
                let point = at(puff.0 * (0.9 + 0.1 * wf), puff.1)
                let s = r * puff.2 * (0.85 + 0.15 * lf)
                ink(context, scallopPath(center: point, radius: s, bumps: 5, depth: 0.16, rotation: Double(index)),
                    fill: index.isMultiple(of: 3) ? p.petalAlt : p.petal, line: p.line, width: lw)
                if s >= 3 {
                    context.fill(circle(point, s * 0.2), with: .color(p.centerDot))
                }
            }
            let face = r * 0.5
            ink(context, scallopPath(center: center, radius: face, bumps: 7, depth: 0.1, rotation: twist / 30), fill: p.center,
                line: p.line, width: lw)
            drawHighlight(context, at: CGPoint(x: center.x - face * 0.5, y: center.y - face * 0.5), size: face * 0.16, color: p.centerDot)
            drawFace(context, flower: flower, at: center, size: face * 0.92, paint: p, lineWidth: lw)

        case .forsythia:
            // 노란 네 갈래 꽃 (X 자) + 주황빛 얼굴
            ring(4, start: 45, offset: r * 0.18, length: r * 0.8 * lf, width: r * 0.5 * wf, tip: .round, color: p.petal)
            faceDisc(r * 0.4)

        case .anemone:
            // 라일락 · 분홍 둥근 꽃잎 6장 + 짙은 꽃술 테 + 크림색 얼굴
            ring(6, offset: r * 0.14, length: r * 0.8 * lf, width: r * 0.76 * wf, tip: .round, color: p.petal, alternate: p.petalAlt)
            ink(context, circle(center, r * 0.46), fill: p.centerDot, line: p.line, width: lw)
            faceDisc(r * 0.34)

        case .peony:
            // 분홍 큰 겹꽃: 둥근 꽃잎 세 겹이 동그랗게 감싼다 (카네이션은 주름 꽃잎 한 겹)
            ring(7, offset: r * 0.3, length: r * 0.68 * lf, width: r * 0.86 * wf, tip: .round, color: p.petalShade)
            ring(6, start: 30, offset: r * 0.26, length: r * 0.56 * lf, width: r * 0.78 * wf, tip: .round, color: p.petal)
            ring(5, start: 12, offset: r * 0.22, length: r * 0.42 * lf, width: r * 0.66 * wf, tip: .round, color: p.petalAlt)
            faceDisc(r * 0.44)

        case .lotus:
            // 옆에서 본 연꽃: 뾰족 꽃잎이 부채처럼 → 가운데 꽃잎에 얼굴
            let base = at(0, 0.72)
            let spread = 0.7 + 0.3 * Double(openness)
            for (angle, length, width, tone) in [(-64.0, 0.98, 0.5, p.petalShade), (64.0, 0.98, 0.5, p.petalShade),
                                                 (-32.0, 1.2, 0.58, p.petalAlt), (32.0, 1.2, 0.58, p.petalAlt)] {
                drawPetal(context, at: base, angle: .degrees(angle * spread), length: r * CGFloat(length) * lf,
                          width: r * CGFloat(width) * wf, tip: .pointed, seed: seed, base: tone, light: p.petalLight,
                          shade: p.petalShade, line: p.line, detailed: false, lineWidth: lw)
            }
            drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.04), angle: .degrees(0), length: r * 1.58, width: r * 0.9 * wf,
                      tip: .pointed, seed: seed + 1, base: p.petal, light: p.petalLight, shade: p.petalShade, line: p.line,
                      detailed: false, lineWidth: lw)
            drawHighlight(context, at: at(-0.2, -0.22), size: r * 0.07, color: p.petalLight)
            drawFace(context, flower: flower, at: at(0, 0.12), size: r * 0.4, paint: p, lineWidth: lw)

        case .morningGlory:
            // 위에서 본 보라 나팔: 다섯 모 둥근 테두리 + 하얀 목에 얼굴
            var points: [CGPoint] = []
            let rim = r * (0.84 + 0.12 * lf)
            for k in 0..<10 {
                let angle = (Double(k) * 36 - 90 + twist) * .pi / 180
                let distance = rim * (k.isMultiple(of: 2) ? 1.0 : 0.84)
                points.append(CGPoint(x: center.x + distance * CGFloat(cos(angle)), y: center.y + distance * CGFloat(sin(angle))))
            }
            ink(context, smoothClosed(points), fill: p.petal, line: p.line, width: lw)
            if r >= 9 {
                for k in 0..<5 {
                    let angle = (Double(k) * 72 - 90 + twist) * .pi / 180
                    var ray = Path()
                    ray.move(to: CGPoint(x: center.x + r * 0.5 * CGFloat(cos(angle)), y: center.y + r * 0.5 * CGFloat(sin(angle))))
                    ray.addLine(to: CGPoint(x: center.x + rim * 0.82 * CGFloat(cos(angle)), y: center.y + rim * 0.82 * CGFloat(sin(angle))))
                    pen(context, ray, color: p.petalAlt, width: lw * 1.2)
                }
            }
            faceDisc(r * 0.46)

        case .plumBlossom:
            // 갈색 잔가지 + 아이보리 둥근 다섯 잎 + 짧은 꽃술
            var twig = Path()
            twig.move(to: at(-1.0, 0.9))
            twig.addQuadCurve(to: at(-0.2, 0.2), control: at(-0.75, 0.3))
            pen(context, twig, color: p.line, width: max(0.8, r * 0.1) + lw * 2)
            pen(context, twig, color: p.centerDot, width: max(0.8, r * 0.1))
            ring(5, start: -90, offset: r * 0.14, length: r * 0.72 * lf, width: r * 0.78 * wf, tip: .round, color: p.petal)
            if r >= 9 {
                for i in 0..<8 {
                    let angle = (Double(i) * 45 + 22 + twist) * .pi / 180
                    let start = CGPoint(x: center.x + r * 0.38 * CGFloat(cos(angle)), y: center.y + r * 0.38 * CGFloat(sin(angle)))
                    let end = CGPoint(x: center.x + r * 0.52 * CGFloat(cos(angle)), y: center.y + r * 0.52 * CGFloat(sin(angle)))
                    var filament = Path()
                    filament.move(to: start)
                    filament.addLine(to: end)
                    pen(context, filament, color: p.centerDot, width: lw * 0.6)
                    context.fill(circle(end, lw * 0.7), with: .color(p.centerDot))
                }
            }
            faceDisc(r * 0.36)

        case .canola:
            // 노란 네 잎 작은 꽃 네 송이 (앞 가운데 송이에 얼굴)
            for (index, spot) in [(0.0, -0.56), (-0.56, -0.08), (0.56, -0.1)].enumerated() {
                drawFloret(context, at: at(CGFloat(spot.0) * wf, CGFloat(spot.1)), size: r * 0.34 * lf, petals: 4,
                           color: index == 0 ? p.petalAlt : p.petal, center: p.center, paint: p, lineWidth: lw,
                           angle: 45 + Double(index) * 15 + twist)
            }
            let main = at(0, 0.26)
            for k in 0..<4 {
                drawPetal(context, at: main, angle: .degrees(45 + Double(k) * 90 + twist), offset: r * 0.06, length: r * 0.5 * lf,
                          width: r * 0.52 * wf, tip: .round, seed: k, base: p.petal, light: p.petalLight, shade: p.petalShade,
                          line: p.line, detailed: false, lineWidth: lw)
            }
            faceDisc(r * 0.3, at: main)

        default:
            break
        }
    }
}
