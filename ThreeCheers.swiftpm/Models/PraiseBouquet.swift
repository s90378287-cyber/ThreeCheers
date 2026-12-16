import CoreGraphics
import Foundation

/// 「나에게 주는 꽃다발」 계산 (순수 로직, 화면 없음). `DebugSelfTest` 에서 그대로 검사한다.
///
/// 분기(3달) 또는 한 해(12달) 동안 달마다 그 달의 꽃(`GardenFlower.of`)을 모은다.
/// 기록이 많았던 달의 꽃은 크게·여러 송이, 적은 달은 작게·한 송이, 0개인 달은 꽃 대신 잎·새싹.
/// 개수는 모두 저장된 실제 기록에서 센 값이다.
struct PraiseBouquet: Equatable {
    /// 한 달치 꽃 묶음
    struct Bunch: Identifiable, Equatable {
        let monthStart: Date
        let month: Int
        let flower: GardenFlower
        let count: Int
        /// 꽃 송이 수 (0개인 달은 0 → 잎·새싹)
        let blooms: Int
        /// 꽃 크기 비율 (0.72 ~ 1.1)
        let scale: CGFloat

        var id: Date { monthStart }
    }

    /// 꽃다발 안에 놓을 것 하나. 좌표는 꽃다발 상자 (가로 1 × 세로 1) 기준.
    struct Placement: Equatable {
        enum Kind: Equatable {
            case flower(GardenFlower)
            case leaf
            case sprout
        }

        let kind: Kind
        let point: CGPoint
        /// 꽃머리 반지름 또는 잎 길이 (상자 가로 1 기준)
        let size: CGFloat
        /// 줄기 기울기 (도, 0 = 똑바로 위)
        let angle: Double
        let seed: Int
    }

    let interval: DateInterval
    let bunches: [Bunch]

    var total: Int { bunches.reduce(0) { $0 + $1.count } }
    var isEmpty: Bool { total == 0 }
    var bloomCount: Int { bunches.reduce(0) { $0 + $1.blooms } }

    /// 꽃다발을 묶는 곳 (리본)
    static let tiePoint = CGPoint(x: 0.5, y: 0.73)

    init(interval: DateInterval, entries: [PraiseEntry], calendar: Calendar = .praise) {
        self.interval = interval
        var months: [Date] = []
        var cursor = calendar.dateInterval(of: .month, for: interval.start)?.start ?? interval.start
        while cursor < interval.end, months.count < 12 {
            months.append(cursor)
            guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = next
        }

        let counts = months.map { start -> Int in
            let end = calendar.date(byAdding: .month, value: 1, to: start) ?? start
            return entries.filter { $0.createdAt >= start && $0.createdAt < end }.count
        }
        let maxCount = counts.max() ?? 0

        bunches = zip(months, counts).map { start, count in
            Bunch(
                monthStart: start,
                month: calendar.component(.month, from: start),
                flower: GardenFlower.of(year: calendar.component(.year, from: start),
                                        month: calendar.component(.month, from: start)),
                count: count,
                blooms: Self.blooms(count: count, maxCount: maxCount),
                scale: Self.scale(count: count, maxCount: maxCount)
            )
        }
    }

    /// 송이 수: 가장 많은 달 대비 2/3 이상(3개 이상)이면 3송이, 1/3 이상(2개 이상)이면 2송이, 그 밖은 1송이
    static func blooms(count: Int, maxCount: Int) -> Int {
        guard count > 0, maxCount > 0 else { return 0 }
        let ratio = Double(count) / Double(maxCount)
        if ratio >= 0.66, count >= 3 { return 3 }
        if ratio >= 0.33, count >= 2 { return 2 }
        return 1
    }

    static func scale(count: Int, maxCount: Int) -> CGFloat {
        guard count > 0, maxCount > 0 else { return 0 }
        return 0.72 + 0.38 * CGFloat(count) / CGFloat(maxCount)
    }

    /// "4분기의 뿌듯 꽃다발" / "2026년의 나에게 주는 꽃다발"
    static func title(isYear: Bool, start: Date, calendar: Calendar = .praise) -> String {
        if isYear {
            return "\(calendar.component(.year, from: start))년의 나에게 주는 꽃다발"
        }
        let quarter = (calendar.component(.month, from: start) - 1) / 3 + 1
        return "\(quarter)분기의 뿌듯 꽃다발"
    }

    /// 꽃·잎 배치. 같은 기록이면 늘 같은 모양 (난수 없음).
    /// - 큰 꽃부터 해바라기 씨앗 배열(137.5°)로 둥근 꽃다발 머리 가운데에서 바깥으로 놓는다.
    /// - 0개인 달은 바깥 둘레에 잎 + 새싹, 그리고 둘레를 받쳐 주는 잎 4장을 늘 둔다.
    func layout() -> [Placement] {
        var heads: [(flower: GardenFlower, scale: CGFloat, seed: Int)] = []
        for (monthIndex, bunch) in bunches.enumerated() where bunch.blooms > 0 {
            for bloom in 0..<bunch.blooms {
                // 한 달의 두 번째·세 번째 송이는 조금 작게
                heads.append((bunch.flower, bunch.scale * (bloom == 0 ? 1 : 0.86), monthIndex * 10 + bloom))
            }
        }
        heads.sort { lhs, rhs in lhs.scale == rhs.scale ? lhs.seed < rhs.seed : lhs.scale > rhs.scale }

        let count = heads.count
        let crowd = CGFloat(min(count, 30))
        let radiusX = 0.27 + crowd * 0.0035
        let radiusY = 0.2 + crowd * 0.0028
        let domeCenter = CGPoint(x: 0.5, y: 0.37)
        let headBase = min(0.17, max(0.062, 0.3 / CGFloat(max(count, 1)).squareRoot()))

        var placements: [Placement] = []

        // 둘레 잎 (늘 4장) + 0개인 달의 잎·새싹
        let emptyMonths = bunches.filter { $0.blooms == 0 }
        var leafAngles: [Double] = [-150, -118, -62, -30]
        for (index, _) in emptyMonths.enumerated() {
            let step = 120.0 / Double(max(emptyMonths.count, 1))
            leafAngles.append(-150 + step * (Double(index) + 0.5))
        }
        for (index, angle) in leafAngles.enumerated() {
            let radians = angle * .pi / 180
            let reach = index < 4 ? 1.08 : 0.98
            let point = CGPoint(x: domeCenter.x + radiusX * reach * CGFloat(cos(radians)),
                                y: domeCenter.y + radiusY * reach * CGFloat(sin(radians)))
            placements.append(Placement(kind: .leaf, point: point, size: index < 4 ? 0.2 : 0.16,
                                        angle: angle + 90, seed: 200 + index))
            if index >= 4 {
                let sprout = CGPoint(x: point.x + 0.03 * CGFloat(cos(radians + 0.6)), y: point.y + 0.02)
                placements.append(Placement(kind: .sprout, point: sprout, size: 0.09, angle: angle + 90, seed: 300 + index))
            }
        }

        for (index, head) in heads.enumerated() {
            let distance = count <= 1 ? 0 : CGFloat((Double(index) + 0.35) / Double(count)).squareRoot()
            let theta = Double(index) * 2.39996 - .pi / 2
            let point = CGPoint(x: domeCenter.x + radiusX * distance * CGFloat(cos(theta)),
                                y: domeCenter.y + radiusY * distance * CGFloat(sin(theta)))
            let lean = Double((point.x - Self.tiePoint.x) / max(Self.tiePoint.y - point.y, 0.05)) * 57.3
            placements.append(Placement(kind: .flower(head.flower), point: point, size: headBase * head.scale,
                                        angle: lean, seed: head.seed))
        }
        return placements
    }
}
