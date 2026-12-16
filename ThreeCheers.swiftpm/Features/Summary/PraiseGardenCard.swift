import SwiftUI

/// 결산 맨 위의 「한 달 뿌듯 정원」.
///
/// 그 달의 날짜를 달력처럼 7칸씩 늘어놓고, 뿌듯을 남긴 날에는 그 달의 꽃이 핀다.
/// 기록이 없는 날은 잔디로 채워 정원이 휑하지 않게 한다. 꽃은 그림 파일 없이 도형으로만 그리고,
/// 색은 지금 테마의 토큰만 쓴다 (테마를 바꾸면 정원 색도 바뀐다).
/// 보여 주는 개수는 모두 저장된 실제 기록에서 센 값이다.
struct PraiseGardenCard: View {
    let month: Date
    let flower: GardenFlower
    let spots: [PraiseGardenSpot]
    let calendar: Calendar
    var now: Date = .now

    private var rows: [[PraiseGardenSpot]] {
        stride(from: 0, to: spots.count, by: 7).map { Array(spots[$0..<min($0 + 7, spots.count)]) }
    }

    private var totalFlowers: Int { spots.reduce(0) { $0 + $1.entryCount } }
    private var bloomedDays: Int { spots.filter { $0.bloom.hasFlower }.count }
    private var monthNumber: Int { calendar.component(.month, from: month) }
    private var isCurrentMonth: Bool { calendar.isDate(month, equalTo: now, toGranularity: .month) }

    private var footer: String {
        if totalFlowers == 0 {
            return isCurrentMonth
                ? "아직 핀 꽃이 없어요. 오늘 뿌듯을 남기면 첫 꽃이 펴요."
                : "\(monthNumber)월에는 핀 꽃이 없어요. 잔디가 다음 꽃을 기다리고 있어요."
        }
        let prefix = isCurrentMonth ? "이번 달" : "\(monthNumber)월에는"
        return "\(prefix) \(totalFlowers)개의 뿌듯으로 정원이 채워졌어요. \(bloomedDays)일 동안 꽃이 폈어요."
    }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                header
                weekdayHeader
                garden
                Text(footer)
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("summary.garden.footer")
                legend
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.garden")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xxs) {
            HStack(spacing: TCSpacing.xs) {
                Image(systemName: "leaf.fill")
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.accent)
                    .accessibilityHidden(true)
                Text(PraiseGarden.title(for: month, flower: flower, calendar: calendar))
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                    .accessibilityIdentifier("summary.garden.title")
            }
            Text("매달 다른 꽃으로 채워져요. 뿌듯을 남긴 날에 꽃이 피어요.")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
        }
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(Array(MonthGrid.weekdaySymbols(calendar: calendar).enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    /// LazyVGrid 대신 VStack + HStack 줄: 카드 높이가 흔들리지 않고 UI 테스트가 모든 칸을 찾을 수 있다.
    private var garden: some View {
        VStack(spacing: TCSpacing.xxs) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 0) {
                    ForEach(rows[rowIndex]) { spot in
                        GardenSpotView(spot: spot, flower: flower, isFuture: isFuture(spot))
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.vertical, TCSpacing.xs)
        .padding(.horizontal, TCSpacing.xxs)
        .background(
            RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                .fill(TCColor.heatLevels[0])
        )
    }

    /// 꽃 크기 안내: 1개 · 2개 · 3개 이상
    private var legend: some View {
        HStack(spacing: TCSpacing.sm) {
            ForEach([GardenBloom.bud, .bloom, .full], id: \.self) { bloom in
                HStack(spacing: TCSpacing.xxs) {
                    GardenPlantView(flower: flower, bloom: bloom)
                        .frame(width: 24, height: 34, alignment: .bottom)
                    Text(bloom == .full ? "3개+" : "\(bloom.rawValue)개")
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityHidden(true)
    }

    private func isFuture(_ spot: PraiseGardenSpot) -> Bool {
        guard let day = spot.day else { return false }
        return day > calendar.startOfDay(for: now)
    }
}

/// 정원 한 칸: 꽃 또는 잔디(34pt) + 날짜 숫자(11pt)
private struct GardenSpotView: View {
    let spot: PraiseGardenSpot
    let flower: GardenFlower
    let isFuture: Bool

    var body: some View {
        if spot.isBlank {
            Color.clear.frame(height: 45)
                .accessibilityHidden(true)
        } else {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    if spot.bloom.hasFlower {
                        GardenPlantView(flower: flower, bloom: spot.bloom)
                    } else {
                        GardenGrassView()
                            .opacity(isFuture ? 0.45 : 1)
                    }
                }
                .frame(height: 34, alignment: .bottom)

                Text("\(spot.dayNumber)")
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
                    .frame(height: 11)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                spot.bloom.hasFlower
                    ? "\(spot.dayNumber)일, 꽃 \(spot.entryCount)송이"
                    : "\(spot.dayNumber)일, 아직 꽃이 없어요"
            )
            .accessibilityIdentifier("garden.spot")
        }
    }
}

/// 꽃 한 송이 + 잎 달린 줄기. 개수에 따라 꽃 크기가 달라진다 (봉오리 0.6 / 2개 0.8 / 3개+ 1.0).
/// 꽃잎 값은 18pt 상자 기준이고, 화면에서는 24pt 로 키워 그린다.
struct GardenPlantView: View {
    let flower: GardenFlower
    let bloom: GardenBloom

    private let drawingBox: CGFloat = 18
    private let displayBox: CGFloat = 24

    var body: some View {
        VStack(spacing: -2) {
            GardenBlossomView(style: flower.style)
                .frame(width: drawingBox, height: drawingBox)
                .scaleEffect(bloom.scale * displayBox / drawingBox)
                .frame(width: displayBox, height: displayBox * bloom.scale)
                .zIndex(1)
            ZStack {
                Capsule()
                    .fill(TCColor.accentMid.opacity(0.7))
                    .frame(width: 1.6, height: 12)
                Ellipse()
                    .fill(TCColor.accentMid.opacity(0.6))
                    .frame(width: 5, height: 2.6)
                    .rotationEffect(.degrees(-30))
                    .offset(x: 2.6, y: 1)
            }
            .frame(height: 12)
        }
    }
}

/// 꽃 머리. 꽃잎 고리 / 이삭 / 송이 세 가지 방식으로 그린다.
private struct GardenBlossomView: View {
    let style: GardenFlowerStyle

    private var petalColor: Color {
        switch style.colorRole {
        case .accentMid: return TCColor.accentMid
        case .secondary: return TCColor.secondary
        case .accentBorder: return TCColor.accentBorder
        case .accent: return TCColor.accent
        }
    }

    var body: some View {
        ZStack {
            switch style.kind {
            case .petals:
                petalRing
            case .spike:
                spike
            case .cluster:
                cluster
            }
        }
    }

    /// 중심 둘레의 꽃잎 고리. 겹이 늘수록 안쪽 꽃잎은 작아지고 엇갈려 놓인다.
    private var petalRing: some View {
        ZStack {
            ForEach(0..<style.layers, id: \.self) { layer in
                let shrink = 1 - CGFloat(layer) * 0.24
                let twist = Double(layer) * 180 / Double(style.petalCount)
                ForEach(0..<style.petalCount, id: \.self) { index in
                    GardenPetal(shape: style.shape)
                        .fill(petalColor)
                        .opacity(layer == 0 ? 1 : 0.8)
                        // 옅은 꽃잎(데이지·코스모스 등)도 바닥과 구분되도록 얇은 테두리
                        .overlay(GardenPetal(shape: style.shape).stroke(TCColor.accent.opacity(0.35), lineWidth: 0.5))
                        .frame(width: style.petalWidth * shrink, height: style.petalLength * shrink)
                        // offset 다음에 rotation 을 해야 꽃잎이 중심 둘레로 돈다
                        .offset(y: -(style.petalLength * shrink * 0.5))
                        .rotationEffect(.degrees(Double(index) * 360 / Double(style.petalCount) + twist))
                }
            }
            Circle()
                .fill(TCColor.secondaryStrong)
                .frame(width: style.centerScale * 2, height: style.centerScale * 2)
        }
    }

    /// 이삭: 위로 갈수록 작아지는 작은 꽃을 지그재그로 쌓는다.
    private var spike: some View {
        VStack(spacing: -1) {
            ForEach(0..<style.petalCount, id: \.self) { index in
                let fromTop = CGFloat(index) / CGFloat(max(style.petalCount - 1, 1))
                Ellipse()
                    .fill(petalColor)
                    .opacity(index == 0 ? 0.75 : 1)
                    .frame(width: style.petalWidth * (0.55 + 0.45 * fromTop), height: style.petalLength)
                    .offset(x: index.isMultiple(of: 2) ? -0.8 : 0.8)
            }
        }
    }

    /// 송이: 가운데 하나 + 둘레 여섯 개의 작은 꽃
    private var cluster: some View {
        ZStack {
            ForEach(0..<style.petalCount, id: \.self) { index in
                let isCenter = index == 0
                Circle()
                    .fill(petalColor)
                    .opacity(isCenter ? 1 : (index.isMultiple(of: 2) ? 0.85 : 1))
                    .frame(width: style.petalWidth, height: style.petalWidth)
                    .offset(y: isCenter ? 0 : -style.petalLength * 0.75)
                    .rotationEffect(.degrees(isCenter ? 0 : Double(index - 1) * 60))
            }
            Circle()
                .fill(TCColor.secondaryStrong)
                .frame(width: style.centerScale, height: style.centerScale)
        }
    }
}

/// 꽃잎 도형: 둥근 타원 / 길쭉한 타원 / 뾰족한 잎 모양
struct GardenPetal: Shape {
    let shape: GardenPetalShape

    func path(in rect: CGRect) -> Path {
        switch shape {
        case .round:
            return Path(ellipseIn: rect)
        case .oval:
            return Path(ellipseIn: rect.insetBy(dx: rect.width * 0.12, dy: 0))
        case .pointed:
            var path = Path()
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                              control: CGPoint(x: rect.maxX + rect.width * 0.4, y: rect.midY))
            path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                              control: CGPoint(x: rect.minX - rect.width * 0.4, y: rect.midY))
            path.closeSubpath()
            return path
        }
    }
}

/// 잔디: 밑동을 조금씩 벌려 세운 잎 세 장 (가운데가 가장 길고, 양옆은 ±16° 기울임)
private struct GardenGrassView: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            blade(height: 7, angle: -16, x: -3.2)
            blade(height: 7, angle: 16, x: 3.2)
            blade(height: 10, angle: 0, x: 0)
        }
        .frame(width: 14, height: 11, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private func blade(height: CGFloat, angle: Double, x: CGFloat) -> some View {
        Capsule()
            .fill(TCColor.accentMid.opacity(0.75))
            .frame(width: 2.4, height: height)
            .rotationEffect(.degrees(angle), anchor: .bottom)
            .offset(x: x)
    }
}
