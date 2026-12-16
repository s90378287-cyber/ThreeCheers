import SwiftUI

// 꽃머리 새 12종 (프리지아 · 물망초 · 은방울꽃 · 목련 · 안개꽃 · 개나리 · 아네모네 · 작약 · 연꽃 · 나팔꽃 · 매화 · 유채꽃).
// 처음 12종과 같은 수채화·구아슈 붓(drawPetal · drawCenter)으로, center 를 가운데로 반지름 r 안에 그린다.
// openness 0.6 이면 꽃잎이 조금 짧고 좁다 (기록 2개 · 반쯤 핀 꽃).
extension TCFlowerPainter {
    static func drawMoreHead(
        _ context: GraphicsContext,
        flower: GardenFlower,
        center: CGPoint,
        radius r: CGFloat,
        openness: CGFloat,
        paint p: TCFlowerPaint,
        garden: TCGardenPaint,
        seed: Int
    ) {
        let lf = 0.74 + 0.26 * openness
        let wf = 0.84 + 0.16 * openness
        let detailed = r >= 9
        let twist = Double(noise(1, seed)) * 10

        func petal(_ angle: Double, at point: CGPoint, offset: CGFloat, length: CGFloat, width: CGFloat, tip: Tip,
                   index: Int, base: Color? = nil, light: Color? = nil, fine: Bool? = nil) {
            drawPetal(context, at: point, angle: .degrees(angle), offset: offset, length: length, width: width, tip: tip,
                      seed: seed &+ index * 13, base: base ?? p.petal, light: light ?? p.petalLight, shade: p.petalShade,
                      line: p.line, detailed: fine ?? detailed)
        }
        func offset(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: center.x + dx * r, y: center.y + dy * r) }

        switch flower {
        case .freesia:
            // 활처럼 휜 줄기 위에 작은 종 모양 꽃이 한 줄로 (끝은 봉오리)
            let start = offset(-0.85, 0.55)
            let control = offset(-0.1, -0.95)
            let end = offset(0.9, -0.35)
            var stem = Path()
            stem.move(to: start)
            stem.addQuadCurve(to: end, control: control)
            context.stroke(stem, with: .color(garden.stem), style: StrokeStyle(lineWidth: max(0.6, r * 0.06), lineCap: .round))
            func on(_ t: CGFloat) -> CGPoint {
                let a = (1 - t) * (1 - t)
                let b = 2 * (1 - t) * t
                let c = t * t
                return CGPoint(x: a * start.x + b * control.x + c * end.x, y: a * start.y + b * control.y + c * end.y)
            }
            let bells = 5
            for i in 0..<bells {
                let t = 0.12 + CGFloat(i) * 0.19
                let size = r * (0.56 - CGFloat(i) * 0.075) * (0.8 + 0.2 * lf)
                let at = on(t)
                if i >= 3 {
                    drawPetal(context, at: at, angle: .degrees(-20 + Double(i) * 12), length: size * 1.1, width: size * 0.55,
                              tip: .pointed, seed: seed + i, base: p.bud, light: p.petalLight, shade: p.petalShade,
                              line: p.line, detailed: false)
                    continue
                }
                // 위로 벌어진 깔때기: 뒤 꽃잎 + 양옆 + 앞, 안쪽 노란 그늘
                let tilt = -25 + Double(i) * 10
                petal(tilt, at: at, offset: 0, length: size * 1.05, width: size * 0.7, tip: .round, index: i * 4, base: p.petalShade)
                petal(tilt - 34 * Double(wf), at: at, offset: 0, length: size, width: size * 0.66, tip: .round, index: i * 4 + 1)
                petal(tilt + 34 * Double(wf), at: at, offset: 0, length: size, width: size * 0.66, tip: .round, index: i * 4 + 2)
                petal(tilt, at: CGPoint(x: at.x, y: at.y + size * 0.05), offset: 0, length: size * 0.78, width: size * 0.6,
                      tip: .round, index: i * 4 + 3, base: p.petalAlt)
                context.fill(circle(CGPoint(x: at.x, y: at.y - size * 0.45), size * 0.12), with: .color(p.center.opacity(0.8)))
            }

        case .forgetMeNot:
            // 하늘색 다섯 잎 작은 꽃 여러 송이 + 노란 꽃심 (흰 테)
            let spots: [(CGFloat, CGFloat, CGFloat)] = [(0, 0, 0.46), (-0.5, -0.32, 0.36), (0.5, -0.28, 0.38),
                                                        (-0.42, 0.42, 0.34), (0.44, 0.44, 0.33), (0.02, -0.66, 0.3),
                                                        (-0.8, 0.06, 0.26), (0.82, 0.08, 0.26)]
            let shown = detailed ? spots.count : 5
            for (index, spot) in spots.prefix(shown).enumerated().reversed() {
                let at = offset(spot.0, spot.1)
                let size = r * spot.2
                for k in 0..<5 {
                    petal(Double(k) * 72 + twist + Double(index) * 17, at: at, offset: size * 0.08, length: size * 0.95 * lf,
                          width: size * 0.95 * wf, tip: .round, index: index * 5 + k,
                          base: index.isMultiple(of: 3) ? p.petalAlt : p.petal, fine: false)
                }
                context.fill(circle(at, size * 0.3), with: .color(Color.white.opacity(0.85)))
                context.fill(circle(at, size * 0.2), with: .color(p.center))
                context.fill(circle(at, size * 0.08), with: .color(p.centerDot.opacity(0.8)))
            }

        case .lilyOfTheValley:
            // 넓은 잎 뒤로, 굽은 줄기에 하얀 종이 대롱대롱
            drawPetal(context, at: offset(-0.35, 0.95), angle: .degrees(-14), length: r * 1.8, width: r * 0.7, tip: .pointed,
                      seed: seed, base: garden.leaf, light: garden.leafLight, shade: garden.leafShade, line: garden.leafShade,
                      detailed: false)
            let start = offset(-0.15, 0.95)
            let control = offset(0.0, -1.05)
            let end = offset(0.95, -0.15)
            var stem = Path()
            stem.move(to: start)
            stem.addQuadCurve(to: end, control: control)
            context.stroke(stem, with: .color(garden.stem), style: StrokeStyle(lineWidth: max(0.6, r * 0.06), lineCap: .round))
            func on(_ t: CGFloat) -> CGPoint {
                let a = (1 - t) * (1 - t)
                let b = 2 * (1 - t) * t
                let c = t * t
                return CGPoint(x: a * start.x + b * control.x + c * end.x, y: a * start.y + b * control.y + c * end.y)
            }
            let bells = 5
            for i in 0..<bells {
                let t = 0.38 + CGFloat(i) * 0.14
                let hang = on(t)
                let size = r * (0.34 - CGFloat(i) * 0.035) * (0.75 + 0.25 * lf)
                let top = CGPoint(x: hang.x, y: hang.y + r * 0.12)
                drawStem(context, from: hang, to: top, bend: r * 0.03, width: max(0.4, r * 0.03), color: garden.stem)
                // 종: 둥근 머리 + 아래 물결 테두리
                var bell = Path()
                bell.move(to: CGPoint(x: top.x - size * 0.7, y: top.y + size * 1.0))
                bell.addQuadCurve(to: CGPoint(x: top.x + size * 0.7, y: top.y + size * 1.0),
                                  control: CGPoint(x: top.x, y: top.y - size * 0.75))
                for k in 0..<3 {
                    let x0 = top.x + size * 0.7 - CGFloat(k) * size * 0.467
                    bell.addQuadCurve(to: CGPoint(x: x0 - size * 0.467, y: top.y + size * 1.0),
                                      control: CGPoint(x: x0 - size * 0.233, y: top.y + size * 1.3))
                }
                bell.closeSubpath()
                context.fill(bell, with: .linearGradient(
                    Gradient(colors: [p.petal, p.petalShade.opacity(0.9)]),
                    startPoint: CGPoint(x: top.x - size * 0.3, y: top.y), endPoint: CGPoint(x: top.x + size * 0.6, y: top.y + size)
                ))
                context.stroke(bell, with: .color(p.line.opacity(0.35)), lineWidth: max(0.3, size * 0.05))
                context.fill(circle(CGPoint(x: top.x - size * 0.2, y: top.y + size * 0.25), size * 0.16),
                             with: .color(Color.white.opacity(0.7)))
            }

        case .magnolia:
            // 도톰한 컵: 크림색 꽃잎, 밑동이 연분홍
            let base = offset(0, 0.62)
            let spread = 16 + 16 * Double(openness)
            for (i, angle) in [-spread * 1.6, spread * 1.6, -spread * 0.55, spread * 0.55].enumerated() {
                drawPetal(context, at: base, angle: .degrees(angle), length: r * (i < 2 ? 1.12 : 1.36), width: r * (i < 2 ? 0.62 : 0.72),
                          tip: .round, seed: seed + i, base: p.petalShade.opacity(0.9), light: p.petalAlt, shade: p.petalShade,
                          line: p.line, detailed: detailed)
            }
            for (i, angle) in [-spread * 0.9, spread * 0.9, 0].enumerated() {
                drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.04), angle: .degrees(angle), length: r * (i == 2 ? 1.22 : 1.14),
                          width: r * 0.62, tip: .round, seed: seed + 10 + i, base: p.petal, light: p.petalAlt,
                          shade: p.petalShade, line: p.line, detailed: detailed)
            }
            // 꽃받침
            for side in [-40.0, 40.0] {
                drawPetal(context, at: base, angle: .degrees(side + 180), length: r * 0.28, width: r * 0.2, tip: .pointed,
                          seed: seed + Int(side), base: garden.leafShade, light: garden.leaf, shade: garden.leafShade,
                          line: garden.leafShade, detailed: false)
            }

        case .babysBreath:
            // 가는 가지 끝에 자잘한 하얀 꽃이 구름처럼
            let clusters: [(CGFloat, CGFloat)] = [(0, -0.2), (-0.5, -0.05), (0.5, -0.02), (-0.28, -0.6), (0.3, -0.58),
                                                   (-0.62, 0.42), (0.6, 0.42), (0, 0.3)]
            let root = offset(0, 0.95)
            for cluster in clusters {
                drawStem(context, from: root, to: offset(cluster.0, cluster.1), bend: r * cluster.0 * 0.2,
                         width: max(0.3, r * 0.022), color: garden.stem.opacity(0.8))
            }
            let florets = detailed ? 5 : 3
            for (ci, cluster) in clusters.enumerated() {
                for k in 0..<florets {
                    let angle = Double(k) * 2.4 + Double(ci)
                    let distance = r * 0.16 * CGFloat(k == 0 ? 0 : 1) * (0.8 + 0.3 * noise(k, ci + seed))
                    let at = CGPoint(x: center.x + r * cluster.0 + distance * CGFloat(cos(angle)),
                                     y: center.y + r * cluster.1 + distance * CGFloat(sin(angle)))
                    let size = r * 0.11 * (0.85 + 0.25 * lf) * (0.85 + 0.2 * noise(k + 5, ci))
                    let puff = blobPath(radius: size, seed: seed + ci * 7 + k, wobble: 0.14, points: 6)
                        .offsetBy(dx: at.x, dy: at.y)
                    context.fill(puff, with: .radialGradient(
                        Gradient(colors: [p.petal, p.petalAlt, p.petalShade.opacity(0.8)]),
                        center: CGPoint(x: at.x - size * 0.3, y: at.y - size * 0.3), startRadius: 0, endRadius: size * 1.3
                    ))
                    context.stroke(puff, with: .color(p.line.opacity(0.18)), lineWidth: max(0.25, size * 0.06))
                    context.fill(circle(at, size * 0.22), with: .color(p.centerDot.opacity(0.55)))
                }
            }

        case .forsythia:
            // 갈색 가지에 노란 네 잎 별꽃
            var branch = Path()
            branch.move(to: offset(-0.95, 0.75))
            branch.addQuadCurve(to: offset(0.95, -0.8), control: offset(-0.15, 0.05))
            context.stroke(branch, with: .color(p.centerDot.opacity(0.85)), style: StrokeStyle(lineWidth: max(0.6, r * 0.07), lineCap: .round))
            let blossoms: [(CGFloat, CGFloat, CGFloat)] = [(-0.55, 0.42, 0.4), (-0.05, 0.02, 0.5), (0.48, -0.45, 0.42),
                                                           (0.12, -0.52, 0.3), (-0.35, -0.05, 0.3)]
            for (index, spot) in blossoms.enumerated() {
                let at = offset(spot.0, spot.1)
                let size = r * spot.2
                for k in 0..<4 {
                    petal(Double(k) * 90 + 20 + Double(index) * 23 + twist, at: at, offset: size * 0.05, length: size * 1.05 * lf,
                          width: size * 0.42 * wf, tip: .pointed, index: index * 4 + k, base: k.isMultiple(of: 2) ? p.petal : p.petalAlt)
                }
                context.fill(circle(at, size * 0.13), with: .color(p.center))
            }

        case .anemone:
            // 큰 둥근 꽃잎 6장 (보라 · 흰 결) + 짙은 남색 꽃심과 수술
            for i in 0..<6 {
                petal(Double(i) * 60 + twist, at: center, offset: r * 0.04, length: r * 0.95 * lf, width: r * 0.82 * wf,
                      tip: .round, index: i, base: i.isMultiple(of: 2) ? p.petal : p.petal.opacity(0.92))
            }
            for i in 0..<6 {
                petal(Double(i) * 60 + 30 + twist, at: center, offset: r * 0.06, length: r * 0.5 * lf, width: r * 0.42 * wf,
                      tip: .round, index: i + 10, base: p.petalAlt.opacity(0.55), fine: false)
            }
            let ring = detailed ? 22 : 12
            for i in 0..<ring {
                let angle = Double(i) / Double(ring) * 2 * .pi
                let at = CGPoint(x: center.x + r * 0.33 * CGFloat(cos(angle)), y: center.y + r * 0.33 * CGFloat(sin(angle)))
                context.fill(circle(at, max(0.4, r * 0.045)), with: .color(p.centerDot.opacity(0.85)))
            }
            drawCenter(context, at: center, radius: r * 0.24, paint: p, dots: detailed ? 8 : 3, seed: seed)

        case .peony:
            // 겹겹이 둥글게 말린 풍성한 꽃
            for i in 0..<9 {
                petal(Double(i) * 40 + twist, at: center, offset: r * 0.2, length: r * 0.76 * lf, width: r * 0.7 * wf,
                      tip: .ruffled, index: i)
            }
            for i in 0..<8 {
                petal(Double(i) * 45 + 20 + twist, at: center, offset: r * 0.12, length: r * 0.6 * lf, width: r * 0.6 * wf,
                      tip: .round, index: i + 20, base: p.petalAlt)
            }
            for i in 0..<7 {
                petal(Double(i) * (360.0 / 7) + 8 + twist, at: center, offset: r * 0.05, length: r * 0.42, width: r * 0.46,
                      tip: .ruffled, index: i + 40)
            }
            for i in 0..<5 {
                petal(Double(i) * 72 + 30, at: center, offset: 0, length: r * 0.26, width: r * 0.32, tip: .round, index: i + 60,
                      base: p.petalShade.opacity(0.85), fine: false)
            }
            context.fill(circle(center, r * 0.06), with: .color(p.center.opacity(0.8)))

        case .lotus:
            // 끝이 뾰족한 맑은 꽃잎이 세 겹 + 노란 연밥
            for i in 0..<8 {
                petal(Double(i) * 45 + 22 + twist, at: center, offset: r * 0.1, length: r * 0.92 * lf, width: r * 0.44 * wf,
                      tip: .pointed, index: i, base: p.petalAlt)
            }
            for i in 0..<8 {
                petal(Double(i) * 45 + twist, at: center, offset: r * 0.08, length: r * 0.74 * lf, width: r * 0.42 * wf,
                      tip: .pointed, index: i + 10)
            }
            for i in 0..<5 {
                petal(Double(i) * 72 + 10 + twist, at: center, offset: r * 0.06, length: r * 0.46, width: r * 0.32,
                      tip: .pointed, index: i + 30, base: p.petalShade.opacity(0.8))
            }
            var c = context
            c.translateBy(x: center.x, y: center.y)
            c.fill(blobPath(radius: r * 0.2, seed: seed, wobble: 0.03), with: .radialGradient(
                Gradient(colors: [p.center, p.centerDot]), center: CGPoint(x: -r * 0.05, y: -r * 0.05), startRadius: 0, endRadius: r * 0.24
            ))
            for i in 0..<(detailed ? 7 : 4) {
                let angle = Double(i) * 2.39996
                let distance = r * 0.12 * CGFloat((Double(i) + 0.5) / 7).squareRoot()
                c.fill(circle(CGPoint(x: distance * CGFloat(cos(angle)), y: distance * CGFloat(sin(angle))), r * 0.025),
                       with: .color(p.centerDot.opacity(0.9)))
            }

        case .morningGlory:
            // 위에서 본 나팔: 다섯 모 둥근 테두리, 가운데로 갈수록 하얗게, 별 모양 결
            var c = context
            c.translateBy(x: center.x, y: center.y)
            c.rotate(by: .degrees(twist))
            let rim = r * (0.82 + 0.14 * lf)
            var points: [CGPoint] = []
            for k in 0..<10 {
                let angle = Double(k) * 36 * .pi / 180 - .pi / 2
                let distance = rim * (k.isMultiple(of: 2) ? 1.0 : 0.9) * (1 + 0.03 * noise(k, seed))
                points.append(CGPoint(x: distance * CGFloat(cos(angle)), y: distance * CGFloat(sin(angle))))
            }
            let trumpet = smoothClosed(points)
            var shadow = c
            shadow.translateBy(x: r * 0.03, y: r * 0.05)
            shadow.fill(trumpet, with: .color(p.petalShade.opacity(0.22)))
            c.fill(trumpet, with: .radialGradient(
                Gradient(stops: [
                    .init(color: p.center, location: 0),
                    .init(color: p.center, location: 0.18),
                    .init(color: p.petalAlt, location: 0.45),
                    .init(color: p.petal, location: 0.8),
                    .init(color: p.petalShade, location: 1),
                ]),
                center: .zero, startRadius: 0, endRadius: rim
            ))
            c.stroke(trumpet, with: .color(p.line.opacity(0.3)), lineWidth: max(0.35, r * 0.025))
            for k in 0..<5 {
                let angle = Double(k) * 72 * .pi / 180 - .pi / 2
                var ray = Path()
                ray.move(to: CGPoint(x: r * 0.12 * CGFloat(cos(angle)), y: r * 0.12 * CGFloat(sin(angle))))
                ray.addLine(to: CGPoint(x: rim * 0.92 * CGFloat(cos(angle)), y: rim * 0.92 * CGFloat(sin(angle))))
                c.stroke(ray, with: .color(p.petalLight.opacity(0.75)), lineWidth: max(0.5, r * 0.07))
            }
            c.fill(circle(.zero, r * 0.1), with: .color(p.centerDot.opacity(0.85)))

        case .plumBlossom:
            // 짙은 작은 가지 + 진분홍 둥근 다섯 잎 + 긴 수술
            var branch = Path()
            branch.move(to: offset(-1.0, 0.82))
            branch.addQuadCurve(to: offset(-0.1, 0.12), control: offset(-0.7, 0.2))
            branch.move(to: offset(-0.55, 0.45))
            branch.addLine(to: offset(-0.85, 0.05))
            context.stroke(branch, with: .color(p.centerDot), style: StrokeStyle(lineWidth: max(0.7, r * 0.1), lineCap: .round))
            for i in 0..<5 {
                petal(Double(i) * 72 + twist, at: center, offset: r * 0.05, length: r * 0.82 * lf, width: r * 0.86 * wf,
                      tip: .round, index: i)
            }
            if detailed {
                for i in 0..<14 {
                    let angle = (Double(i) * (360.0 / 14) + twist) * .pi / 180
                    let length = r * (0.42 + 0.06 * noise(i, seed))
                    let end = CGPoint(x: center.x + length * CGFloat(cos(angle)), y: center.y + length * CGFloat(sin(angle)))
                    drawStem(context, from: center, to: end, bend: 0, width: max(0.3, r * 0.022), color: p.petalShade.opacity(0.7))
                    context.fill(circle(end, r * 0.045), with: .color(p.center))
                }
            }
            context.fill(circle(center, r * 0.12), with: .color(p.petalShade.opacity(0.8)))

        case .canola:
            // 노란 네 잎 작은 꽃이 둥글게 모인 송이 + 위쪽 초록 봉오리
            let spots: [(CGFloat, CGFloat)] = [(0, 0.05), (-0.42, 0.2), (0.42, 0.22), (-0.22, -0.3), (0.24, -0.28),
                                               (-0.6, -0.12), (0.62, -0.08), (0, 0.5), (-0.4, 0.58), (0.42, 0.56)]
            let shown = detailed ? spots.count : 6
            for (index, spot) in spots.prefix(shown).enumerated().reversed() {
                let at = offset(spot.0, spot.1)
                let size = r * 0.3
                for k in 0..<4 {
                    petal(Double(k) * 90 + 45 + Double(index) * 19 + twist, at: at, offset: size * 0.06, length: size * 0.95 * lf,
                          width: size * 0.82 * wf, tip: .round, index: index * 4 + k,
                          base: index.isMultiple(of: 2) ? p.petal : p.petalAlt, fine: false)
                }
                context.fill(circle(at, size * 0.16), with: .color(p.center))
            }
            for k in 0..<3 {
                let at = offset(-0.18 + CGFloat(k) * 0.18, -0.68 - (k == 1 ? 0.12 : 0))
                context.fill(blobPath(radius: r * 0.09, seed: seed + k, wobble: 0.1).offsetBy(dx: at.x, dy: at.y),
                             with: .color(p.bud))
            }

        default:
            break
        }
    }
}
