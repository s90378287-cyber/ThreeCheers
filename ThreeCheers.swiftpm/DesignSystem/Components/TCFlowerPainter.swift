import SwiftUI

/// 뿌듯 꽃 캐릭터 그림 (SwiftUI `Canvas` 용 벡터 그림, 이모지·그림 파일 없음).
///
/// 앱 아이콘 V1(라일락 바탕의 노란 튤립 캐릭터)과 같은 굵은 선 카툰 스타일:
/// - 외곽선: 굵고 균일한 짙은 먹갈색, 선 끝·모서리는 둥글게. 꽃·잎·줄기·흙이 모두 같은 두께 (`lineWidth(radius:)`).
/// - 채움: 플랫 컬러 한 가지. 꽃심·컵 왼쪽 위에만 옅은 하이라이트 1개. 그라데이션·번짐·종이 질감 없음.
/// - 얼굴: 꽃심(해바라기·데이지 등)이나 앞 꽃잎(튤립·목련 등)에 감은 웃음 눈 + 분홍 볼터치 + 작은 입. 24종마다 얼굴이 조금씩 다르다 (`face(for:)`).
/// - 밀도: 정원 칸 40pt 에서도 선과 얼굴이 읽히도록 꽃잎 수·장식을 줄였다.
/// 결산 정원, 꽃다발, 공유 카드, 홈 화면 위젯이 모두 이 그림을 쓴다.
enum TCFlowerPainter {

    // MARK: - 기본 도형

    /// -1...1 사이의 고정 난수 (같은 입력이면 늘 같은 값)
    static func noise(_ index: Int, _ seed: Int) -> CGFloat {
        let value = sin(Double(index) * 12.9898 + Double(seed) * 78.233) * 43758.5453
        return CGFloat((value - value.rounded(.down)) * 2 - 1)
    }

    /// 꽃머리 반지름에 맞춘 외곽선 두께. 작을수록 반지름 대비 굵게 (40pt 칸에서도 선이 읽히게).
    static func lineWidth(radius r: CGFloat) -> CGFloat {
        max(0.7, min(r * 0.085, 1.2 + r * 0.03))
    }

    /// 꽃잎 끝 모양
    enum Tip {
        /// 둥글고 넓은 끝 (동백·데이지)
        case round
        /// 뾰족한 끝 (해바라기·연꽃·잎)
        case pointed
        /// 끝이 살짝 갈라진 하트 (벚꽃)
        case notched
        /// 끝에 작은 톱니 (코스모스)
        case toothed
        /// 물결처럼 주름진 끝 (카네이션·작약)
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
    /// 카툰 스타일이라 기본은 매끈한 곡선 (wobble 0).
    static func petalPath(length: CGFloat, width: CGFloat, tip: Tip, seed: Int, wobble: CGFloat = 0) -> Path {
        let shape = profile(tip)
        let peak = shape.a / (shape.a + shape.b)
        let norm = pow(peak, shape.a) * pow(1 - peak, shape.b)
        let steps = 10
        func half(_ s: Double) -> CGFloat {
            CGFloat(pow(s, shape.a) * pow(1 - s, shape.b) / norm) * width / 2
        }

        var left: [CGPoint] = []
        var right: [CGPoint] = []
        for k in 1..<steps {
            let s = Double(k) / Double(steps)
            let y = -length * CGFloat(s)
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
            top = [CGPoint(x: -tipHalf * 0.6, y: -length * 0.99), CGPoint(x: 0, y: -length * 0.84),
                   CGPoint(x: tipHalf * 0.6, y: -length * 0.99)]
        case .toothed:
            top = [CGPoint(x: -tipHalf * 0.7, y: -length * 0.99), CGPoint(x: -tipHalf * 0.3, y: -length * 0.9),
                   CGPoint(x: 0, y: -length), CGPoint(x: tipHalf * 0.3, y: -length * 0.9),
                   CGPoint(x: tipHalf * 0.7, y: -length * 0.99)]
        case .ruffled:
            top = (0...4).map { j in
                CGPoint(x: -tipHalf * 1.05 + 2.1 * tipHalf * CGFloat(j) / 4,
                        y: -length * (j.isMultiple(of: 2) ? 0.99 : 0.88))
            }
        }

        var points: [CGPoint] = [CGPoint(x: 0, y: 0)]
        points += left
        points += top
        points += right.reversed()
        if wobble > 0 {
            for index in points.indices where index > 0 {
                points[index].x += width * wobble * noise(index, seed)
                points[index].y += length * wobble * 0.5 * noise(index + 50, seed)
            }
        }
        return smoothClosed(points)
    }

    /// 살짝 울퉁불퉁한 원 (유칼립투스 잎·리본 매듭)
    static func blobPath(radius: CGFloat, seed: Int, wobble: CGFloat = 0.06, points count: Int = 10) -> Path {
        let points = (0..<count).map { index -> CGPoint in
            let angle = Double(index) / Double(count) * 2 * .pi
            let r = radius * (1 + wobble * noise(index, seed))
            return CGPoint(x: r * CGFloat(cos(angle)), y: r * CGFloat(sin(angle)))
        }
        return smoothClosed(points)
    }

    /// 둥근 혹이 bumps 개 달린 구름 모양 (수국·안개꽃·흙 둔덕). depth 는 혹이 들어가는 깊이 비율.
    /// stretch 는 세로 배율 (라벤더 이삭처럼 길쭉하게).
    static func scallopPath(center: CGPoint, radius: CGFloat, bumps: Int, depth: CGFloat = 0.14, rotation: Double = 0,
                            stretch: CGFloat = 1) -> Path {
        var path = Path()
        let step = 2 * Double.pi / Double(bumps)
        func at(_ angle: Double, _ r: CGFloat) -> CGPoint {
            CGPoint(x: center.x + r * CGFloat(cos(angle)), y: center.y + r * stretch * CGFloat(sin(angle)))
        }
        let inner = radius * (1 - depth)
        path.move(to: at(rotation, inner))
        for k in 0..<bumps {
            let a0 = rotation + Double(k) * step
            let a1 = a0 + step
            let mid = (a0 + a1) / 2
            path.addQuadCurve(to: at(a1, inner), control: at(mid, radius * (1 + depth * 0.9)))
        }
        path.closeSubpath()
        return path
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

    /// 네 갈래 반짝이 (아이콘처럼 안쪽으로 둥글게 파인 별)
    static func sparklePath(center: CGPoint, size: CGFloat) -> Path {
        let s = size
        let pinch = s * 0.16
        var path = Path()
        path.move(to: CGPoint(x: center.x, y: center.y - s))
        path.addQuadCurve(to: CGPoint(x: center.x + s, y: center.y), control: CGPoint(x: center.x + pinch, y: center.y - pinch))
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y + s), control: CGPoint(x: center.x + pinch, y: center.y + pinch))
        path.addQuadCurve(to: CGPoint(x: center.x - s, y: center.y), control: CGPoint(x: center.x - pinch, y: center.y + pinch))
        path.addQuadCurve(to: CGPoint(x: center.x, y: center.y - s), control: CGPoint(x: center.x - pinch, y: center.y - pinch))
        path.closeSubpath()
        return path
    }

    // MARK: - 칠하기

    /// 플랫 채움 + 굵은 둥근 외곽선 (모든 도형의 기본 붓)
    static func ink(_ context: GraphicsContext, _ path: Path, fill: Color, line: Color, width: CGFloat) {
        context.fill(path, with: .color(fill))
        context.stroke(path, with: .color(line), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// 둥근 끝 선 (눈·입·잎맥·꽃술)
    static func pen(_ context: GraphicsContext, _ path: Path, color: Color, width: CGFloat) {
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    /// 왼쪽 위 옅은 하이라이트 (꽃 하나에 1개)
    static func drawHighlight(_ context: GraphicsContext, at point: CGPoint, size: CGFloat, color: Color) {
        guard size >= 1.4 else { return }
        var c = context
        c.translateBy(x: point.x, y: point.y)
        c.rotate(by: .degrees(-35))
        c.fill(Path(ellipseIn: CGRect(x: -size, y: -size * 0.55, width: size * 2, height: size * 1.1)),
               with: .color(color.opacity(0.85)))
    }

    // MARK: - 꽃잎·잎·줄기

    /// 꽃잎 한 장 (플랫 채움 + 외곽선). center 에서 angle 방향으로 offset 만큼 떨어진 곳에 밑동을 둔다.
    /// light · shade · detailed 는 예전 호출과 맞추려고 남겨 둔 값이다 (카툰 꽃잎은 한 가지 색으로만 칠한다).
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
        detailed: Bool = true,
        lineWidth: CGFloat? = nil
    ) {
        var c = context
        c.translateBy(x: center.x, y: center.y)
        c.rotate(by: angle)
        c.translateBy(x: 0, y: -offset)
        let path = petalPath(length: length, width: width, tip: tip, seed: seed)
        ink(c, path, fill: base, line: line, width: lineWidth ?? max(0.6, min(length, width) * 0.14))
    }

    /// 통통한 잎 한 장 + (크면) 잎맥 한 줄
    static func drawLeaf(
        _ context: GraphicsContext,
        at base: CGPoint,
        angle: Angle,
        length: CGFloat,
        width: CGFloat,
        seed: Int,
        garden: TCGardenPaint,
        detailed: Bool = true,
        lineWidth: CGFloat? = nil
    ) {
        let lw = lineWidth ?? max(0.6, width * 0.16)
        var c = context
        c.translateBy(x: base.x, y: base.y)
        c.rotate(by: angle)
        let path = petalPath(length: length, width: width, tip: .pointed, seed: seed)
        ink(c, path, fill: garden.leaf, line: garden.outline, width: lw)
        guard detailed, length >= lw * 7 else { return }
        var vein = Path()
        vein.move(to: CGPoint(x: 0, y: -length * 0.16))
        vein.addQuadCurve(to: CGPoint(x: width * 0.04, y: -length * 0.7), control: CGPoint(x: width * 0.12, y: -length * 0.42))
        pen(c, vein, color: garden.outline, width: lw * 0.75)
    }

    /// 외곽선이 있는 통통한 줄기 (먹갈색 굵은 선 위에 초록 선)
    static func drawStem(
        _ context: GraphicsContext,
        from start: CGPoint,
        to end: CGPoint,
        bend: CGFloat,
        width: CGFloat,
        color: Color,
        lineWidth: CGFloat? = nil,
        outline: Color = TCRGB(hex: TCFlowerPalette.outlineHex).color
    ) {
        var path = Path()
        path.move(to: start)
        let control = CGPoint(x: (start.x + end.x) / 2 + bend, y: (start.y + end.y) / 2)
        path.addQuadCurve(to: end, control: control)
        let lw = lineWidth ?? max(0.5, width * 0.4)
        context.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: width + lw * 2, lineCap: .round))
        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }

    /// 외곽선 있는 둥근 꽃심 (얼굴이 놓이는 자리) + 하이라이트
    static func drawDisc(_ context: GraphicsContext, at center: CGPoint, radius: CGFloat, fill: Color, paint: TCFlowerPaint, lineWidth lw: CGFloat) {
        ink(context, circle(center, radius), fill: fill, line: paint.line, width: lw)
        drawHighlight(context, at: CGPoint(x: center.x - radius * 0.5, y: center.y - radius * 0.52), size: radius * 0.17,
                      color: paint.petalLight)
    }

    // MARK: - 얼굴

    /// 얼굴 생김새. 눈 5가지 × 입 5가지 중 꽃마다 다른 조합을 쓴다 (같은 얼굴 복사 없음).
    struct Face: Equatable, Hashable {
        enum Eyes: CaseIterable { case arch, wide, small, wink, lashes }
        enum Mouth: CaseIterable { case smile, grin, tiny, cat, nose }
        let eyes: Eyes
        let mouth: Mouth
    }

    /// 꽃별 얼굴 (모두 감은 웃음 눈 계열 + 볼터치. 윙크는 한쪽만 뜬 눈)
    static func face(for flower: GardenFlower) -> Face {
        switch flower {
        case .cherry: return Face(eyes: .arch, mouth: .smile)
        case .tulip: return Face(eyes: .arch, mouth: .nose)
        case .sunflower: return Face(eyes: .wide, mouth: .grin)
        case .daisy: return Face(eyes: .arch, mouth: .grin)
        case .lavender: return Face(eyes: .small, mouth: .tiny)
        case .cosmos: return Face(eyes: .arch, mouth: .cat)
        case .hydrangea: return Face(eyes: .wide, mouth: .smile)
        case .zinnia: return Face(eyes: .small, mouth: .grin)
        case .rose: return Face(eyes: .wink, mouth: .smile)
        case .dandelion: return Face(eyes: .wide, mouth: .cat)
        case .carnation: return Face(eyes: .lashes, mouth: .tiny)
        case .camellia: return Face(eyes: .wide, mouth: .nose)
        case .freesia: return Face(eyes: .lashes, mouth: .grin)
        case .forgetMeNot: return Face(eyes: .small, mouth: .smile)
        case .lilyOfTheValley: return Face(eyes: .arch, mouth: .tiny)
        case .magnolia: return Face(eyes: .lashes, mouth: .smile)
        case .babysBreath: return Face(eyes: .wide, mouth: .tiny)
        case .forsythia: return Face(eyes: .small, mouth: .cat)
        case .anemone: return Face(eyes: .lashes, mouth: .nose)
        case .peony: return Face(eyes: .lashes, mouth: .cat)
        case .lotus: return Face(eyes: .small, mouth: .nose)
        case .morningGlory: return Face(eyes: .wink, mouth: .grin)
        case .plumBlossom: return Face(eyes: .wink, mouth: .tiny)
        case .canola: return Face(eyes: .wink, mouth: .cat)
        }
    }

    /// 감은 웃음 눈 + 분홍 볼터치 + 작은 입. center 는 얼굴 가운데, size 는 얼굴 반지름 (꽃심 반지름).
    static func drawFace(_ context: GraphicsContext, flower: GardenFlower, at center: CGPoint, size f: CGFloat,
                         paint: TCFlowerPaint, lineWidth: CGFloat) {
        let face = face(for: flower)
        let lw = max(0.45, min(lineWidth * 0.92, f * 0.15))
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: center.x + x * f, y: center.y + y * f) }

        // 볼터치 (먼저 칠해 눈·입 선이 위에 오게)
        if f >= 2.4 {
            for side in [-1.0, 1.0] as [CGFloat] {
                let spot = p(side * 0.6, 0.24)
                context.fill(Path(ellipseIn: CGRect(x: spot.x - f * 0.18, y: spot.y - f * 0.12, width: f * 0.36, height: f * 0.24)),
                             with: .color(paint.blush))
            }
        }

        // 눈
        let spread: CGFloat = face.eyes == .wide ? 0.46 : (face.eyes == .small ? 0.36 : 0.4)
        let half: CGFloat = face.eyes == .small ? 0.13 : 0.17
        let rise: CGFloat = face.eyes == .small ? 0.12 : 0.15
        let eyeY: CGFloat = -0.08
        func arch(_ x: CGFloat) -> Path {
            var path = Path()
            path.move(to: p(x - half, eyeY + rise * 0.35))
            path.addQuadCurve(to: p(x + half, eyeY + rise * 0.35), control: p(x, eyeY - rise * 1.65))
            return path
        }
        for side in [-1.0, 1.0] as [CGFloat] {
            let x = side * spread
            if face.eyes == .wink && side > 0 {
                // 한쪽은 동그랗게 뜬 눈 (윙크)
                context.fill(circle(p(x, eyeY - rise * 0.2), max(lw * 0.75, f * 0.085)), with: .color(paint.line))
                continue
            }
            pen(context, arch(x), color: paint.line, width: lw)
            if face.eyes == .lashes && f >= 3 {
                var lash = Path()
                lash.move(to: p(x + side * half * 0.95, eyeY + rise * 0.2))
                lash.addLine(to: p(x + side * (half + 0.09), eyeY - rise * 0.25))
                pen(context, lash, color: paint.line, width: lw * 0.8)
            }
        }

        // 입
        switch face.mouth {
        case .smile, .tiny:
            let w: CGFloat = face.mouth == .tiny ? 0.1 : 0.16
            var mouth = Path()
            mouth.move(to: p(-w, 0.2))
            mouth.addQuadCurve(to: p(w, 0.2), control: p(0, 0.2 + w * 1.5))
            pen(context, mouth, color: paint.line, width: lw)
        case .grin:
            var mouth = Path()
            mouth.move(to: p(-0.17, 0.16))
            mouth.addQuadCurve(to: p(0.17, 0.16), control: p(0, 0.13))
            mouth.addQuadCurve(to: p(-0.17, 0.16), control: p(0, 0.6))
            mouth.closeSubpath()
            ink(context, mouth, fill: paint.mouth, line: paint.line, width: lw * 0.9)
        case .cat:
            var mouth = Path()
            mouth.move(to: p(-0.16, 0.19))
            mouth.addQuadCurve(to: p(0, 0.2), control: p(-0.08, 0.36))
            mouth.addQuadCurve(to: p(0.16, 0.19), control: p(0.08, 0.36))
            pen(context, mouth, color: paint.line, width: lw)
        case .nose:
            // 아이콘 튤립처럼 작은 코 + 웃는 입
            if f >= 3 {
                let nose = Path(ellipseIn: CGRect(x: center.x - f * 0.075, y: center.y + f * 0.04, width: f * 0.15, height: f * 0.11))
                ink(context, nose, fill: paint.mouth, line: paint.line, width: lw * 0.7)
            }
            var mouth = Path()
            mouth.move(to: p(-0.14, 0.27))
            mouth.addQuadCurve(to: p(0.14, 0.27), control: p(0, 0.47))
            pen(context, mouth, color: paint.line, width: lw)
        }
    }

    /// 봉오리용 작은 점 눈 + 볼터치
    static func drawDotFace(_ context: GraphicsContext, at center: CGPoint, size f: CGFloat, paint: TCFlowerPaint, lineWidth: CGFloat) {
        let dot = max(0.38, min(f * 0.09, lineWidth * 0.62))
        for side in [-1.0, 1.0] as [CGFloat] {
            context.fill(circle(CGPoint(x: center.x + side * f * 0.36, y: center.y), dot), with: .color(paint.line))
            if f >= 2.6 {
                context.fill(Path(ellipseIn: CGRect(x: center.x + side * f * 0.62 - f * 0.15, y: center.y + f * 0.12,
                                                    width: f * 0.3, height: f * 0.2)),
                             with: .color(paint.blush))
            }
        }
    }

    // MARK: - 꽃머리 (24종, 모두 얼굴 있는 캐릭터)

    /// 활짝 핀(또는 반쯤 핀) 꽃머리. center 를 가운데로 반지름 r 안에 그린다.
    /// openness 0.6 이면 꽃잎이 조금 짧고 좁다 (기록 2개 · 반쯤 핀 꽃). lineWidth 를 주지 않으면 r 에 맞춘 두께.
    static func drawHead(
        _ context: GraphicsContext,
        flower: GardenFlower,
        center: CGPoint,
        radius r: CGFloat,
        openness: CGFloat = 1,
        paint p: TCFlowerPaint,
        garden: TCGardenPaint,
        seed: Int,
        lineWidth: CGFloat? = nil
    ) {
        let lw = lineWidth ?? self.lineWidth(radius: r)
        let lf = 0.78 + 0.22 * openness
        let wf = 0.86 + 0.14 * openness
        let twist = Double(noise(1, seed)) * 6

        func ring(_ count: Int, start: Double = 0, offset: CGFloat, length: CGFloat, width: CGFloat, tip: Tip, color: Color) {
            for i in 0..<count {
                drawPetal(context, at: center, angle: .degrees(start + twist + Double(i) * 360 / Double(count)), offset: offset,
                          length: length, width: width, tip: tip, seed: seed &+ i * 13, base: color, light: p.petalLight,
                          shade: p.petalShade, line: p.line, detailed: false, lineWidth: lw)
            }
        }
        func faceDisc(_ radius: CGFloat, fill: Color? = nil) {
            drawDisc(context, at: center, radius: radius, fill: fill ?? p.center, paint: p, lineWidth: lw)
            drawFace(context, flower: flower, at: center, size: radius, paint: p, lineWidth: lw)
        }

        switch flower {
        case .cherry:
            ring(5, start: -90 + 36, offset: r * 0.2, length: r * 0.76 * lf, width: r * 0.78 * wf, tip: .notched, color: p.petal)
            faceDisc(r * 0.46)

        case .tulip:
            drawCup(context, flower: flower, center: center, radius: r, openness: openness, paint: p, lineWidth: lw)

        case .sunflower:
            ring(14, offset: r * 0.44, length: r * 0.54 * lf, width: r * 0.3 * wf, tip: .pointed, color: p.petal)
            faceDisc(r * 0.54)

        case .daisy:
            ring(12, offset: r * 0.32, length: r * 0.66 * lf, width: r * 0.3 * wf, tip: .round, color: p.petal)
            faceDisc(r * 0.45)

        case .lavender:
            // 라일락 이삭: 꽃망울이 오돌토돌한 길쭉한 이삭 + 꼭대기 꽃망울, 이삭 가운데에 얼굴
            let spike = CGPoint(x: center.x, y: center.y + r * 0.08)
            ink(context, circle(CGPoint(x: center.x, y: center.y - r * 0.86), r * 0.15), fill: p.petalShade, line: p.line, width: lw)
            ink(context, scallopPath(center: spike, radius: r * 0.5 * wf, bumps: 12, depth: 0.13, rotation: .pi / 12,
                                     stretch: 1.72),
                fill: p.petal, line: p.line, width: lw)
            drawHighlight(context, at: CGPoint(x: center.x - r * 0.2, y: center.y - r * 0.4), size: r * 0.07, color: p.petalLight)
            drawFace(context, flower: flower, at: CGPoint(x: center.x, y: center.y + r * 0.12), size: r * 0.42, paint: p, lineWidth: lw)

        case .cosmos:
            ring(8, start: 22.5, offset: r * 0.24, length: r * 0.74 * lf, width: r * 0.48 * wf, tip: .toothed, color: p.petal)
            faceDisc(r * 0.42)

        case .hydrangea:
            // 하늘색 꽃 뭉치 (구름 모양) + 라일락 작은 꽃 몇 송이 + 얼굴
            let cloud = scallopPath(center: center, radius: r * 0.9 * (0.9 + 0.1 * openness), bumps: 11, depth: 0.13, rotation: twist / 30)
            ink(context, cloud, fill: p.petal, line: p.line, width: lw)
            // 작은 꽃 무늬: 큰 그림(꽃다발·확대)은 선 있는 꽃, 40pt 칸은 선 없는 라일락 점꽃 (얼굴이 또렷하게)
            let spots: [(Double, CGFloat)] = [(-130, 0.64), (-50, 0.64), (200, 0.6), (-10, 0.62), (160, 0.66)]
            if r < 18 {
                for spot in spots.prefix(4) {
                    let angle = spot.0 * .pi / 180
                    let at = CGPoint(x: center.x + r * spot.1 * CGFloat(cos(angle)), y: center.y + r * spot.1 * CGFloat(sin(angle)))
                    for k in 0..<4 {
                        let a = Double(k) * .pi / 2 + .pi / 4
                        context.fill(circle(CGPoint(x: at.x + r * 0.075 * CGFloat(cos(a)), y: at.y + r * 0.075 * CGFloat(sin(a))), r * 0.07),
                                     with: .color(p.petalAlt))
                    }
                }
            }
            for (index, spot) in spots.enumerated() where r >= 18 {
                let angle = spot.0 * .pi / 180
                let at = CGPoint(x: center.x + r * spot.1 * CGFloat(cos(angle)), y: center.y + r * spot.1 * CGFloat(sin(angle)))
                drawFloret(context, at: at, size: r * 0.2, petals: 4, color: index.isMultiple(of: 2) ? p.petalAlt : p.petalShade,
                           center: p.petalLight, paint: p, lineWidth: lw * 0.8, angle: 45 + Double(index) * 20)
            }
            drawHighlight(context, at: CGPoint(x: center.x - r * 0.32, y: center.y - r * 0.18), size: r * 0.08, color: p.petalLight)
            drawFace(context, flower: flower, at: CGPoint(x: center.x, y: center.y + r * 0.12), size: r * 0.46, paint: p, lineWidth: lw)

        case .zinnia:
            ring(12, offset: r * 0.34, length: r * 0.62 * lf, width: r * 0.36 * wf, tip: .round, color: p.petal)
            ring(10, start: 18, offset: r * 0.26, length: r * 0.42 * lf, width: r * 0.32 * wf, tip: .round, color: p.petalAlt)
            faceDisc(r * 0.4)

        case .rose:
            // 코럴 겹꽃: 바깥 꽃잎 → 안쪽 꽃잎 → 동그란 얼굴 + 위쪽 말린 꽃잎 선
            ring(5, start: 18, offset: r * 0.28, length: r * 0.68 * lf, width: r * 0.8 * wf, tip: .round, color: p.petalShade)
            ring(5, start: 54, offset: r * 0.22, length: r * 0.5 * lf, width: r * 0.66 * wf, tip: .round, color: p.petal)
            let disc = r * 0.52
            drawDisc(context, at: center, radius: disc, fill: p.center, paint: p, lineWidth: lw)
            var curl = Path()
            curl.move(to: CGPoint(x: center.x - disc * 0.55, y: center.y - disc * 0.42))
            curl.addQuadCurve(to: CGPoint(x: center.x + disc * 0.5, y: center.y - disc * 0.5),
                              control: CGPoint(x: center.x, y: center.y - disc * 0.95))
            if r >= 7 { pen(context, curl, color: p.line, width: lw * 0.8) }
            drawFace(context, flower: flower, at: CGPoint(x: center.x, y: center.y + disc * 0.08), size: disc * 0.95, paint: p, lineWidth: lw)

        case .dandelion:
            // 노란 민들레 + 옆에 떠다니는 하얀 홀씨 (활짝 2개, 반쯤 1개)
            let puffs: [(CGFloat, CGFloat, CGFloat)] = [(0.9, -0.74, 0.15), (1.0, -0.2, 0.11)]
            for puff in puffs.prefix(openness >= 0.9 ? 2 : 1) {
                let at = CGPoint(x: center.x + r * puff.0, y: center.y + r * puff.1)
                var stalk = Path()
                stalk.move(to: at)
                stalk.addLine(to: CGPoint(x: at.x - r * 0.06, y: at.y + r * puff.2 * 2.2))
                pen(context, stalk, color: p.line, width: lw * 0.7)
                ink(context, circle(at, r * puff.2), fill: Color.white, line: p.line, width: lw * 0.8)
            }
            ring(12, start: 15, offset: r * 0.3, length: r * 0.56 * lf, width: r * 0.22 * wf, tip: .round, color: p.petalShade)
            ring(12, offset: r * 0.26, length: r * 0.52 * lf, width: r * 0.22 * wf, tip: .round, color: p.petal)
            faceDisc(r * 0.44)

        case .carnation:
            ring(8, offset: r * 0.26, length: r * 0.7 * lf, width: r * 0.62 * wf, tip: .ruffled, color: p.petal)
            faceDisc(r * 0.44, fill: p.petalAlt)

        case .camellia:
            ring(6, offset: r * 0.16, length: r * 0.8 * lf, width: r * 0.82 * wf, tip: .round, color: p.petal)
            ring(5, start: 30, offset: r * 0.14, length: r * 0.56 * lf, width: r * 0.6 * wf, tip: .round, color: p.petalAlt)
            faceDisc(r * 0.42)

        case .freesia, .forgetMeNot, .lilyOfTheValley, .magnolia, .babysBreath, .forsythia,
             .anemone, .peony, .lotus, .morningGlory, .plumBlossom, .canola:
            drawMoreHead(context, flower: flower, center: center, radius: r, openness: openness, paint: p,
                         garden: garden, seed: seed, lineWidth: lw)
        }
    }

    /// 아이콘 V1 의 튤립 컵: 뒤 꽃잎 두 장이 앞 컵의 홈 사이로 보이고, 컵 앞면에 얼굴.
    static func drawCup(_ context: GraphicsContext, flower: GardenFlower, center: CGPoint, radius r: CGFloat, openness: CGFloat,
                        paint p: TCFlowerPaint, lineWidth lw: CGFloat) {
        let sx = 0.86 + 0.14 * openness
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: center.x + x * r * sx, y: center.y + y * r) }
        // 뒤 꽃잎 (진한 노랑)
        for side in [-1.0, 1.0] as [CGFloat] {
            var back = Path()
            back.move(to: q(side * 0.1, -0.2))
            back.addQuadCurve(to: q(side * 0.36, -0.78), control: q(side * 0.06, -0.66))
            back.addQuadCurve(to: q(side * 0.66, -0.36), control: q(side * 0.66, -0.78))
            back.closeSubpath()
            ink(context, back, fill: p.petalShade, line: p.line, width: lw)
        }
        // 앞 컵: 양 끝 꽃잎 · 가운데 꽃잎 끝이 위로, 그 사이 홈 두 개
        var cup = Path()
        cup.move(to: q(-0.8, -0.56))
        cup.addCurve(to: q(0, 0.92), control1: q(-0.98, 0.22), control2: q(-0.62, 0.92))
        cup.addCurve(to: q(0.8, -0.56), control1: q(0.62, 0.92), control2: q(0.98, 0.22))
        cup.addQuadCurve(to: q(0.3, -0.2), control: q(0.52, -0.52))
        cup.addQuadCurve(to: q(0, -0.86), control: q(0.24, -0.72))
        cup.addQuadCurve(to: q(-0.3, -0.2), control: q(-0.24, -0.72))
        cup.addQuadCurve(to: q(-0.8, -0.56), control: q(-0.52, -0.52))
        cup.closeSubpath()
        ink(context, cup, fill: p.petal, line: p.line, width: lw)
        drawHighlight(context, at: q(-0.5, -0.12), size: r * 0.1, color: p.petalLight)
        drawFace(context, flower: flower, at: q(0, 0.22), size: r * 0.62, paint: p, lineWidth: lw)
    }

    /// 작은 꽃 한 송이 (수국 꽃 뭉치·유채꽃·물망초 곁꽃): 둥근 꽃잎 petals 장 + 꽃심
    static func drawFloret(_ context: GraphicsContext, at point: CGPoint, size s: CGFloat, petals: Int, color: Color, center: Color,
                           paint p: TCFlowerPaint, lineWidth lw: CGFloat, angle: Double = 0) {
        for k in 0..<petals {
            drawPetal(context, at: point, angle: .degrees(angle + Double(k) * 360 / Double(petals)), offset: s * 0.08,
                      length: s * 0.95, width: s * (petals <= 4 ? 0.95 : 0.8), tip: .round, seed: k, base: color,
                      light: p.petalLight, shade: p.petalShade, line: p.line, detailed: false, lineWidth: lw)
        }
        ink(context, circle(point, s * 0.32), fill: center, line: p.line, width: lw)
    }

    /// 꽃봉오리 (기록 1개): 오므린 통통한 봉오리 + 꽃받침 + 아주 작은 점 눈. base 는 봉오리 밑동, r 은 봉오리 크기.
    static func drawBud(
        _ context: GraphicsContext,
        flower: GardenFlower,
        base: CGPoint,
        radius r: CGFloat,
        paint p: TCFlowerPaint,
        garden: TCGardenPaint,
        seed: Int,
        lineWidth: CGFloat? = nil
    ) {
        let lw = lineWidth ?? self.lineWidth(radius: r * 1.6)
        if flower == .lavender {
            // 라벤더: 작은 이삭
            for t in 0..<3 {
                for side in [-1.0, 1.0] as [CGFloat] {
                    ink(context, circle(CGPoint(x: base.x + side * r * 0.42, y: base.y - r * (0.45 + CGFloat(t) * 0.5)), r * 0.24),
                        fill: p.petalShade, line: p.line, width: lw)
                }
            }
            let body = Path(ellipseIn: CGRect(x: base.x - r * 0.44, y: base.y - r * 2.0, width: r * 0.88, height: r * 2.0))
            ink(context, body, fill: p.bud, line: p.line, width: lw)
            drawDotFace(context, at: CGPoint(x: base.x, y: base.y - r * 0.8), size: r * 0.5, paint: p, lineWidth: lw)
            return
        }
        // 꽃받침 (봉오리 뒤 양옆)
        for side in [-1.0, 1.0] {
            drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.05), angle: .degrees(side * 48), length: r * 0.9,
                      width: r * 0.52, tip: .pointed, seed: seed, base: garden.leaf, light: garden.leafLight,
                      shade: garden.leafShade, line: garden.outline, detailed: false, lineWidth: lw)
        }
        // 오므린 봉오리: 아래가 둥글고 위가 살짝 뾰족한 통통한 모양
        var bud = Path()
        bud.move(to: CGPoint(x: base.x, y: base.y - r * 1.9))
        bud.addCurve(to: CGPoint(x: base.x, y: base.y), control1: CGPoint(x: base.x + r * 0.55, y: base.y - r * 1.55),
                     control2: CGPoint(x: base.x + r * 1.05, y: base.y - r * 0.05))
        bud.addCurve(to: CGPoint(x: base.x, y: base.y - r * 1.9), control1: CGPoint(x: base.x - r * 1.05, y: base.y - r * 0.05),
                     control2: CGPoint(x: base.x - r * 0.55, y: base.y - r * 1.55))
        bud.closeSubpath()
        ink(context, bud, fill: p.bud, line: p.line, width: lw)
        // 오므린 꽃잎 겹선
        if r >= 3.5 {
            var fold = Path()
            fold.move(to: CGPoint(x: base.x - r * 0.08, y: base.y - r * 1.72))
            fold.addQuadCurve(to: CGPoint(x: base.x + r * 0.45, y: base.y - r * 1.02), control: CGPoint(x: base.x + r * 0.42, y: base.y - r * 1.45))
            pen(context, fold, color: p.line, width: lw * 0.75)
        }
        drawDotFace(context, at: CGPoint(x: base.x, y: base.y - r * 0.62), size: r * 0.62, paint: p, lineWidth: lw)
        // 꽃받침 앞쪽 작은 잎 두 장
        for side in [-1.0, 1.0] {
            drawPetal(context, at: CGPoint(x: base.x, y: base.y + r * 0.12), angle: .degrees(side * 70), length: r * 0.62,
                      width: r * 0.42, tip: .pointed, seed: seed + 3, base: garden.leaf, light: garden.leafLight,
                      shade: garden.leafShade, line: garden.outline, detailed: false, lineWidth: lw)
        }
    }

    // MARK: - 정원 칸

    /// 흙 둔덕 (위가 울퉁불퉁한 반달 + 흙 알갱이 점)
    static func drawMound(_ context: GraphicsContext, center cx: CGFloat, top: CGFloat, bottom: CGFloat, width: CGFloat,
                          garden: TCGardenPaint, lineWidth lw: CGFloat, seed: Int) {
        let half = width / 2
        let height = bottom - top
        var mound = Path()
        mound.move(to: CGPoint(x: cx - half, y: bottom))
        mound.addQuadCurve(to: CGPoint(x: cx - half * 0.45, y: top + height * 0.25), control: CGPoint(x: cx - half * 0.85, y: top + height * 0.3))
        mound.addQuadCurve(to: CGPoint(x: cx + half * 0.1, y: top + height * 0.05), control: CGPoint(x: cx - half * 0.2, y: top - height * 0.12))
        mound.addQuadCurve(to: CGPoint(x: cx + half * 0.55, y: top + height * 0.3), control: CGPoint(x: cx + half * 0.38, y: top - height * 0.05))
        mound.addQuadCurve(to: CGPoint(x: cx + half, y: bottom), control: CGPoint(x: cx + half * 0.92, y: top + height * 0.35))
        mound.closeSubpath()
        ink(context, mound, fill: garden.soil, line: garden.outline, width: lw)
        guard width > lw * 12 else { return }
        let grains: [(CGFloat, CGFloat)] = [(-0.5, 0.62), (-0.12, 0.45), (0.3, 0.68), (0.62, 0.72)]
        for (index, grain) in grains.enumerated() {
            let point = CGPoint(x: cx + half * (grain.0 + 0.05 * noise(index, seed)), y: top + height * grain.1)
            context.fill(Path(ellipseIn: CGRect(x: point.x - lw * 0.75, y: point.y - lw * 0.45, width: lw * 1.5, height: lw * 0.9)),
                         with: .color(garden.soilShade))
        }
    }

    /// 정원 한 칸의 식물. 기록 0개면 흙 + 두 잎 새싹, 1개 봉오리, 2개 반쯤 핀 꽃(얼굴 등장), 3개+ 활짝 핀 꽃과 반짝이.
    /// 높이 40pt 기준 단위(unit)로 그린다.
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
        let lw = max(0.6, 1.05 * unit)
        let cx = size.width / 2
        let moundTop = size.height - 6.2 * unit
        let moundBottom = size.height - lw * 0.8
        let groundY = moundTop + 1.6 * unit
        let moundWidth = min(size.width * 0.74, 28 * unit)
        let stemWidth = max(0.8, 1.6 * unit)

        func mound() {
            drawMound(context, center: cx, top: moundTop, bottom: moundBottom, width: moundWidth, garden: garden,
                      lineWidth: lw, seed: seed)
        }

        if isFuture {
            var faded = context
            faded.opacity = 0.4
            drawMound(faded, center: cx, top: moundTop, bottom: moundBottom, width: moundWidth, garden: garden,
                      lineWidth: lw, seed: seed)
            return
        }

        guard look.bloom.hasFlower else {
            // 아주 작은 두 잎 새싹 (얼굴 없음)
            let tilt = Double(noise(2, seed)) * 8
            let top = CGPoint(x: cx, y: groundY - 5.5 * unit)
            drawStem(context, from: CGPoint(x: cx, y: groundY + 1 * unit), to: top, bend: 0.5 * unit, width: stemWidth * 0.85,
                     color: garden.stem, lineWidth: lw)
            drawLeaf(context, at: top, angle: .degrees(-58 + tilt), length: 5.2 * unit, width: 3.6 * unit, seed: seed,
                     garden: garden, detailed: false, lineWidth: lw)
            drawLeaf(context, at: top, angle: .degrees(54 + tilt), length: 5.8 * unit, width: 3.8 * unit, seed: seed + 1,
                     garden: garden, detailed: false, lineWidth: lw)
            mound()
            return
        }

        if look.bloom == .bud {
            let r = look.headRadius * unit * 0.95
            let budBase = CGPoint(x: cx, y: groundY - 8.5 * unit)
            drawStem(context, from: CGPoint(x: cx, y: groundY + 1 * unit), to: budBase, bend: 0.8 * unit, width: stemWidth,
                     color: garden.stem, lineWidth: lw)
            drawLeaf(context, at: CGPoint(x: cx + 0.4 * unit, y: groundY - 2.4 * unit), angle: .degrees(56), length: 6.4 * unit,
                     width: 3.8 * unit, seed: seed, garden: garden, detailed: false, lineWidth: lw)
            mound()
            drawBud(context, flower: flower, base: budBase, radius: r * 0.9, paint: paint, garden: garden, seed: seed, lineWidth: lw)
            return
        }

        // 굵은 외곽선 때문에 칸 위쪽이 잘리지 않게 시각 크기를 살짝 줄인다 (headRadius 비율은 그대로)
        let r = look.headRadius * unit * 0.9
        let stemLength = 7.5 * unit
        let headY = max(r + lw + 0.6 * unit, groundY - stemLength - r)
        let head = CGPoint(x: cx, y: headY)

        // 곁들여 핀 작은 꽃 (4개 이상)
        var companions: [CGPoint] = []
        if look.companions > 0 {
            let sides: [CGFloat] = look.companions >= 2 ? [-1, 1] : [-1]
            for side in sides {
                let small = 5 * unit
                let point = CGPoint(x: cx + side * min(r * 0.95 + small * 0.4, size.width / 2 - small - lw), y: groundY - 4.5 * unit - small)
                drawStem(context, from: CGPoint(x: cx, y: groundY + 1 * unit), to: point, bend: side * 1.2 * unit,
                         width: stemWidth * 0.8, color: garden.stem, lineWidth: lw)
                companions.append(point)
            }
        }

        drawStem(context, from: CGPoint(x: cx, y: groundY + 1 * unit), to: CGPoint(x: cx, y: head.y + r * 0.3), bend: 0.8 * unit,
                 width: stemWidth, color: garden.stem, lineWidth: lw)
        drawLeaf(context, at: CGPoint(x: cx + 0.4 * unit, y: groundY - 2.2 * unit), angle: .degrees(58), length: 7 * unit,
                 width: 4 * unit, seed: seed, garden: garden, detailed: false, lineWidth: lw)
        if look.bloom == .full {
            drawLeaf(context, at: CGPoint(x: cx - 0.4 * unit, y: groundY - 1.6 * unit), angle: .degrees(-60), length: 6.4 * unit,
                     width: 3.7 * unit, seed: seed + 1, garden: garden, detailed: false, lineWidth: lw)
        }
        mound()

        for (index, point) in companions.enumerated() {
            drawHead(context, flower: flower, center: point, radius: 5 * unit, openness: 0.9, paint: paint, garden: garden,
                     seed: seed + 100 + index, lineWidth: lw * 0.85)
        }

        drawHead(context, flower: flower, center: head, radius: r, openness: look.openness, paint: paint, garden: garden,
                 seed: seed, lineWidth: lw)

        // 노란 4각 반짝이 (3개 이상: 2개, 5개 이상: 3개)
        let spots: [(Double, CGFloat)] = [(-35, 3), (210, 2.4), (-150, 2)]
        for (angle, sparkle) in spots.prefix(look.sparkles) {
            let radians = angle * .pi / 180
            var point = CGPoint(x: head.x + (r + 3 * unit) * CGFloat(cos(radians)),
                                y: head.y + (r + 0.5 * unit) * CGFloat(sin(radians)))
            point.x = min(max(point.x, sparkle * unit), size.width - sparkle * unit)
            point.y = max(point.y, sparkle * unit)
            context.fill(sparklePath(center: point, size: sparkle * unit), with: .color(garden.sparkle))
        }
    }
}
