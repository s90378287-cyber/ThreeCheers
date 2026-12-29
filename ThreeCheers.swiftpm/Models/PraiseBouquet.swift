import CoreGraphics
import Foundation

/// 「나에게 주는 꽃다발」 계산 (순수 로직, 화면 없음). `DebugSelfTest` 에서 그대로 검사한다.
///
/// 분기(3달) 또는 한 해(12달) 동안 달마다 그 달에 받은 꽃씨의 꽃(24종)을 모은다.
/// - 송이 수: 그 기간 뿌듯 개수가 많을수록 뚜렷하게 늘어난다 (`stemCount`).
/// - 꽃 크기·모양: 그 달에 하루 1개 남긴 날은 봉오리(0.55배), 2개는 반쯤 핀 꽃(0.8배),
///   3개 이상은 활짝 핀 큰 꽃(1.0~1.15배). 그 달의 날짜별 비율대로 섞는다.
/// - 기록이 없는 날·달은 풀·유칼립투스·고사리·잎 다발 같은 초록 풀이 빈자리를 채운다.
/// 개수는 모두 저장된 실제 기록에서 센 값이다.
struct PraiseBouquet: Equatable {
    /// 꽃 한 송이의 자란 정도 (그날 남긴 뿌듯 개수)
    enum Stage: Int, Equatable, CaseIterable {
        /// 하루 1개: 작은 봉오리
        case bud
        /// 하루 2개: 반쯤 핀 꽃
        case half
        /// 하루 3개 이상: 활짝 핀 큰 꽃
        case full

        /// 기본 크기 배율
        var scale: CGFloat {
            switch self {
            case .bud: return 0.55
            case .half: return 0.8
            case .full: return 1.0
            }
        }

        init(dayCount: Int) {
            switch dayCount {
            case ...1: self = .bud
            case 2: self = .half
            default: self = .full
            }
        }
    }

    /// 꽃 사이·바깥을 채우는 초록 풀
    enum Green: Int, Equatable, CaseIterable {
        case grass
        case eucalyptus
        case fern
        case leafSpray
        case leaf
    }

    /// 한 달치 꽃 묶음
    struct Bunch: Identifiable, Equatable {
        let monthStart: Date
        let month: Int
        let flower: GardenFlower
        /// 아직 오지 않은 달 (꽃씨를 받기 전이라 꽃 이름을 보여 주지 않는다)
        let isFuture: Bool
        let count: Int
        /// 기록한 날 수와 그중 하루 1개 · 2개 · 3개 이상인 날 수
        let recordedDays: Int
        let budDays: Int
        let halfDays: Int
        let fullDays: Int
        /// 3개 이상 남긴 날의 하루 평균 (활짝 핀 꽃을 1.0~1.15배로 키운다)
        let fullAverage: Double
        /// 이 달의 봉오리 · 반쯤 핀 꽃 · 활짝 핀 꽃 송이 수
        var buds: Int = 0
        var halves: Int = 0
        var fulls: Int = 0

        /// 꽃 송이 수 (0개인 달은 0 → 초록 풀·새싹)
        var blooms: Int { buds + halves + fulls }

        var id: Date { monthStart }

        /// 이 달 활짝 핀 꽃 크기 (1.0 ~ 1.15)
        var fullScale: CGFloat { 1.0 + 0.05 * CGFloat(min(3, max(0, fullAverage - 3))) }
    }

    /// 꽃다발 안에 놓을 것 하나. 좌표는 꽃다발 상자 (가로 1 × 세로 1) 기준.
    struct Placement: Equatable {
        enum Kind: Equatable {
            case flower(GardenFlower, Stage)
            case green(Green)
            case sprout
        }

        let kind: Kind
        /// 꽃머리 가운데 · 봉오리 밑동 · 풀 끝
        let point: CGPoint
        /// 꽃머리 반지름 또는 풀 길이 (상자 가로 1 기준)
        let size: CGFloat
        /// 기울기 (도, 0 = 똑바로 위)
        let angle: Double
        let seed: Int
        /// 0 뒷단(초록 풀 · 큰 꽃 일부) · 1 중간단(메인 꽃) · 2 앞단(봉오리 · 작은 잎)
        let layer: Int

        var isFlower: Bool { if case .flower = kind { return true } else { return false } }
    }

    let interval: DateInterval
    let bunches: [Bunch]
    let isYear: Bool
    /// 기간 안 날짜 수와 그중 기록한 날 수 (빈 날만큼 초록 풀을 더한다)
    let dayCount: Int
    let recordedDayCount: Int

    var total: Int { bunches.reduce(0) { $0 + $1.count } }
    var isEmpty: Bool { total == 0 }
    var bloomCount: Int { bunches.reduce(0) { $0 + $1.blooms } }
    var budCount: Int { bunches.reduce(0) { $0 + $1.buds } }
    var halfCount: Int { bunches.reduce(0) { $0 + $1.halves } }
    var fullCount: Int { bunches.reduce(0) { $0 + $1.fulls } }

    /// 꽃다발을 묶는 곳 (리본)
    static let tiePoint = CGPoint(x: 0.5, y: 0.73)

    /// - flowerFor: 그 달의 꽃 (앱은 달마다 받은 꽃씨 `PraiseGarden.seededFlower`, 테스트·그림 모음은 고정 공식)
    init(interval: DateInterval, entries: [PraiseEntry], calendar: Calendar = .praise, now: Date = .now,
         flowerFor: ((Date) -> GardenFlower)? = nil) {
        self.interval = interval
        var months: [Date] = []
        var cursor = calendar.dateInterval(of: .month, for: interval.start)?.start ?? interval.start
        while cursor < interval.end, months.count < 12 {
            months.append(cursor)
            guard let next = calendar.date(byAdding: .month, value: 1, to: cursor) else { break }
            cursor = next
        }
        isYear = months.count > 3

        var raw: [Bunch] = []
        var days = 0
        var recorded = 0
        for start in months {
            let end = calendar.date(byAdding: .month, value: 1, to: start) ?? start
            var perDay: [Int: Int] = [:]
            for entry in entries where entry.createdAt >= start && entry.createdAt < end {
                perDay[calendar.component(.day, from: entry.createdAt), default: 0] += 1
            }
            let stages = perDay.values.map(Stage.init(dayCount:))
            let fullCounts = perDay.values.filter { $0 >= 3 }
            days += calendar.range(of: .day, in: .month, for: start)?.count ?? 30
            recorded += perDay.count
            raw.append(Bunch(
                monthStart: start,
                month: calendar.component(.month, from: start),
                flower: flowerFor?(start) ?? PraiseGarden.seededFlower(for: start),
                isFuture: start > now,
                count: perDay.values.reduce(0, +),
                recordedDays: perDay.count,
                budDays: stages.filter { $0 == .bud }.count,
                halfDays: stages.filter { $0 == .half }.count,
                fullDays: stages.filter { $0 == .full }.count,
                fullAverage: fullCounts.isEmpty ? 0 : Double(fullCounts.reduce(0, +)) / Double(fullCounts.count)
            ))
        }
        dayCount = days
        recordedDayCount = recorded

        // 송이 수를 달마다 나누고, 달 안에서 봉오리·반쯤·활짝을 날짜 비율대로 나눈다
        let total = raw.reduce(0) { $0 + $1.count }
        let stems = Self.stemCount(total: total, isYear: isYear)
        let perMonth = Self.distribute(stems, weights: raw.map { $0.count })
        bunches = zip(raw, perMonth).map { bunch, blooms in
            var copy = bunch
            let split = Self.distribute(blooms, weights: [bunch.budDays, bunch.halfDays, bunch.fullDays], preferLast: true)
            copy.buds = split[0]
            copy.halves = split[1]
            copy.fulls = split[2]
            return copy
        }
    }

    /// 예전 공식의 달별 꽃 (자체 테스트 · 그림 모음처럼 꽃씨 저장소를 건드리면 안 되는 곳)
    static func legacyFlowers(_ calendar: Calendar) -> (Date) -> GardenFlower {
        { date in
            GardenFlower.legacy(year: calendar.component(.year, from: date), month: calendar.component(.month, from: date))
        }
    }

    // MARK: - 송이 수

    /// 그 기간 뿌듯 개수 → 꽃 송이 수. 많이 남길수록 뚜렷하게 늘어난다.
    /// - 분기: 1~5개 3~5송이 · 10~20개 8~12송이 · 30~50개 14~20송이 · 60개 이상 22~28송이
    /// - 연간: 최소 5송이 ~ 최대 42송이
    static func stemCount(total: Int, isYear: Bool) -> Int {
        guard total > 0 else { return 0 }
        let table: [(Double, Double)] = isYear
            ? [(1, 5), (10, 9), (30, 16), (60, 22), (100, 28), (200, 36), (365, 42)]
            : [(1, 3), (5, 5), (10, 8), (20, 12), (30, 14), (50, 20), (60, 22), (100, 28)]
        let x = Double(total)
        guard let last = table.last else { return 0 }
        if x >= last.0 { return Int(last.1) }
        for index in 1..<table.count where x <= table[index].0 {
            let (x0, y0) = table[index - 1]
            let (x1, y1) = table[index]
            return Int((y0 + (y1 - y0) * (x - x0) / (x1 - x0)).rounded())
        }
        return Int(last.1)
    }

    /// `amount` 를 무게 비율대로 나눈다 (가장 큰 나머지 방식, 난수 없음).
    /// 무게가 있는 칸은 amount 가 넉넉하면 적어도 1씩 받는다.
    /// - preferLast: 모자랄 때 뒤 칸(활짝 핀 꽃)부터 1씩 준다
    static func distribute(_ amount: Int, weights: [Int], preferLast: Bool = false) -> [Int] {
        var result = Array(repeating: 0, count: weights.count)
        let sum = weights.reduce(0, +)
        guard amount > 0, sum > 0 else { return result }
        let present = weights.indices.filter { weights[$0] > 0 }
        var left = amount
        // 1) 무게 있는 칸마다 1씩 (모자라면 큰 무게 · 뒤 칸 먼저)
        let order = present.sorted { lhs, rhs in
            if preferLast { return lhs > rhs }
            return weights[lhs] == weights[rhs] ? lhs < rhs : weights[lhs] > weights[rhs]
        }
        for index in order where left > 0 {
            result[index] = 1
            left -= 1
        }
        guard left > 0 else { return result }
        // 2) 남은 것을 비율대로
        let shares = weights.map { Double($0) / Double(sum) * Double(left) }
        var given = 0
        for index in weights.indices {
            let whole = Int(shares[index].rounded(.down))
            result[index] += whole
            given += whole
        }
        let remainders = weights.indices
            .filter { weights[$0] > 0 }
            .sorted { lhs, rhs in
                let a = shares[lhs] - shares[lhs].rounded(.down)
                let b = shares[rhs] - shares[rhs].rounded(.down)
                return a == b ? lhs > rhs : a > b
            }
        for index in remainders.prefix(left - given) { result[index] += 1 }
        return result
    }

    /// "4분기의 뿌듯 꽃다발" / "2026년의 나에게 주는 꽃다발"
    static func title(isYear: Bool, start: Date, calendar: Calendar = .praise) -> String {
        if isYear {
            return String(localized: "\(String(calendar.component(.year, from: start)))년의 나에게 주는 꽃다발", bundle: .l10n, locale: L10n.locale)
        }
        let quarter = (calendar.component(.month, from: start) - 1) / 3 + 1
        return String(localized: "\(quarter)분기의 뿌듯 꽃다발", bundle: .l10n, locale: L10n.locale)
    }

    // MARK: - 배치

    /// 초록 풀 수: 늘 깔리는 바탕 + 기록 없는 달 · 빈 날만큼 더
    var greenCount: Int {
        let base = isYear ? 11 : 9
        let emptyMonths = bunches.filter { $0.count == 0 }.count
        let emptyRatio = dayCount > 0 ? 1 - Double(recordedDayCount) / Double(dayCount) : 1
        return min(26, base + min(8, emptyMonths * 2) + Int((emptyRatio * 6).rounded()))
    }

    /// 꽃 · 풀 배치. 같은 기록이면 늘 같은 모양 (난수 없음).
    /// ① 뒷단: 부채꼴로 퍼진 초록 풀 + 위쪽 큰 꽃 · ② 중간단: 활짝 · 반쯤 핀 꽃이 30% 정도 겹친 둥근 머리
    /// · ③ 앞단: 봉오리와 작은 잎이 아래 둘레와 사이사이에.
    func layout() -> [Placement] {
        var placements: [Placement] = []

        // 꽃 목록: 큰 꽃 → 중간 꽃 → 봉오리. 같은 단계는 송이 많은 달 먼저.
        var main: [(flower: GardenFlower, stage: Stage, scale: CGFloat, seed: Int)] = []
        var buds: [(flower: GardenFlower, seed: Int)] = []
        for (monthIndex, bunch) in bunches.enumerated() {
            for index in 0..<bunch.fulls {
                main.append((bunch.flower, .full, bunch.fullScale - CGFloat(index % 3) * 0.03, monthIndex * 40 + index))
            }
            for index in 0..<bunch.halves {
                main.append((bunch.flower, .half, Stage.half.scale, monthIndex * 40 + 15 + index))
            }
            for index in 0..<bunch.buds {
                buds.append((bunch.flower, monthIndex * 40 + 28 + index))
            }
        }
        main.sort { lhs, rhs in lhs.scale == rhs.scale ? lhs.seed < rhs.seed : lhs.scale > rhs.scale }
        // 봉오리는 달을 섞어 둘레에 고르게
        buds.sort { lhs, rhs in
            let a = (lhs.seed % 40) * 13 + lhs.seed / 40
            let b = (rhs.seed % 40) * 13 + rhs.seed / 40
            return a == b ? lhs.seed < rhs.seed : a < b
        }

        let stems = main.count + buds.count
        let crowd = min(1, CGFloat(stems) / 30)
        let center = CGPoint(x: 0.5, y: 0.37)
        let radiusX = 0.22 + 0.12 * crowd
        let radiusY = 0.17 + 0.09 * crowd
        // 송이 크기: 큰 꽃이 많을수록 조금씩 작게 (서로 30% 정도 겹치는 정도)
        let weight = main.reduce(CGFloat(0)) { $0 + $1.scale * $1.scale } + CGFloat(buds.count) * 0.3
        let headBase = min(0.15, max(0.05, 0.27 / max(weight, 1).squareRoot()))

        func lean(_ point: CGPoint) -> Double {
            Double((point.x - Self.tiePoint.x) / max(Self.tiePoint.y - point.y, 0.05)) * 57.3
        }

        // ① 뒷단 초록 풀: 위쪽 부채꼴 (꽃 머리 밖으로 삐져나오게)
        let greens = isEmpty ? greenCount + 4 : greenCount
        let kinds: [Green] = [.eucalyptus, .fern, .grass, .leafSpray, .leaf]
        let fanStart = -172.0
        let fanEnd = -8.0
        for index in 0..<greens {
            let t = greens == 1 ? 0.5 : Double(index) / Double(greens - 1)
            let jitter = Double(TCNoise.value(index, 11)) * 7
            let angle = fanStart + (fanEnd - fanStart) * t + jitter
            let radians = angle * .pi / 180
            let wobble: CGFloat = 0.2 * abs(TCNoise.value(index, 23))
            let middleBoost: CGFloat = isEmpty ? 0 : 0.08 * (1 - CGFloat(abs(t - 0.5)) * 2)
            let reach: CGFloat = 1.02 + wobble + middleBoost
            let point = CGPoint(x: center.x + radiusX * reach * CGFloat(cos(radians)),
                                y: center.y + radiusY * reach * CGFloat(sin(radians)) - 0.02)
            let kind = kinds[(index * 3 + (isYear ? 1 : 0)) % kinds.count]
            let length: CGFloat = kind == .leaf ? 0.15 : 0.2 + 0.06 * CGFloat(abs(TCNoise.value(index, 31)))
            placements.append(Placement(kind: .green(kind), point: clamp(point), size: length,
                                        angle: lean(point), seed: 500 + index, layer: 0))
        }
        // 꽃 사이사이 잎 다발 (뒷단)
        let inner = isEmpty ? 5 : min(7, 2 + stems / 5)
        for index in 0..<inner {
            let theta = Double(index) * 2.39996 + 0.9
            let distance = 0.55 + 0.3 * CGFloat(abs(TCNoise.value(index, 41)))
            let point = CGPoint(x: center.x + radiusX * distance * CGFloat(cos(theta)),
                                y: center.y + radiusY * distance * CGFloat(sin(theta)))
            let kind: Green = index.isMultiple(of: 2) ? .leafSpray : .eucalyptus
            placements.append(Placement(kind: .green(kind), point: clamp(point), size: 0.14,
                                        angle: lean(point), seed: 600 + index, layer: 0))
        }

        // ①② 메인 꽃: 해바라기 씨앗 배열(137.5°)로 가운데 큰 꽃부터 바깥으로.
        //     머리 위쪽에 놓인 꽃은 뒷단(0), 나머지는 중간단(1).
        let mainCount = main.count
        for (index, head) in main.enumerated() {
            let distance = mainCount <= 1 ? 0 : 0.88 * CGFloat((Double(index) + 0.45) / Double(mainCount)).squareRoot()
            let theta = Double(index) * 2.39996 - .pi / 2
            let point = CGPoint(x: center.x + radiusX * distance * CGFloat(cos(theta)),
                                y: center.y + radiusY * distance * CGFloat(sin(theta)))
            let layer = point.y < center.y - radiusY * 0.45 ? 0 : 1
            placements.append(Placement(kind: .flower(head.flower, head.stage), point: clamp(point),
                                        size: headBase * head.scale, angle: lean(point), seed: head.seed, layer: layer))
        }

        // ③ 앞단 봉오리: 아래 둘레 → 위 둘레 → 사이사이
        for (index, bud) in buds.enumerated() {
            let ring: (start: Double, end: Double, distance: CGFloat)
            let slot: Int
            let slots: Int
            let lower = max(3, (buds.count + 1) / 2)
            if index < lower {
                ring = (24, 156, 0.95)
                slot = index
                slots = lower
            } else {
                ring = (-160, -20, 1.0)
                slot = index - lower
                slots = max(1, buds.count - lower)
            }
            let t = slots == 1 ? 0.5 : (Double(slot) + 0.5) / Double(slots)
            let angle = (ring.start + (ring.end - ring.start) * t + Double(TCNoise.value(index, 53)) * 6) * .pi / 180
            let point = CGPoint(x: center.x + radiusX * ring.distance * CGFloat(cos(angle)),
                                y: center.y + radiusY * ring.distance * CGFloat(sin(angle)))
            placements.append(Placement(kind: .flower(bud.flower, .bud), point: clamp(point),
                                        size: headBase * Stage.bud.scale * 1.25, angle: lean(point) * 1.2,
                                        seed: bud.seed, layer: 2))
        }

        // ③ 앞단 작은 잎: 포장지 위 둘레에서 바깥으로
        let frontLeaves: [(CGFloat, CGFloat, Double)] = [(0.27, 0.6, -62), (0.73, 0.6, 62), (0.37, 0.64, -32), (0.63, 0.64, 32)]
        for (index, leaf) in frontLeaves.enumerated() {
            placements.append(Placement(kind: .green(.leaf), point: CGPoint(x: leaf.0, y: leaf.1), size: 0.1,
                                        angle: leaf.2, seed: 700 + index, layer: 2))
        }
        // 기록 없는 달마다 앞단에 새싹 하나
        let emptyMonths = bunches.indices.filter { bunches[$0].count == 0 }
        for (order, monthIndex) in emptyMonths.enumerated() {
            let t = emptyMonths.count == 1 ? 0.5 : Double(order) / Double(emptyMonths.count - 1)
            let point = CGPoint(x: 0.36 + 0.28 * CGFloat(t), y: 0.615 + 0.012 * CGFloat(order % 2))
            placements.append(Placement(kind: .sprout, point: point, size: 0.065,
                                        angle: Double(point.x - 0.5) * 120, seed: 800 + monthIndex, layer: 2))
        }
        return placements
    }

    private func clamp(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(0.97, max(0.03, point.x)), y: min(0.97, max(0.03, point.y)))
    }
}

/// 배치에 쓰는 고정 흔들림 (-1 ~ 1). 같은 값이면 늘 같은 결과.
enum TCNoise {
    static func value(_ index: Int, _ seed: Int) -> CGFloat {
        let x = sin(Double(index) * 12.9898 + Double(seed) * 78.233) * 43758.5453
        return CGFloat((x - x.rounded(.down)) * 2 - 1)
    }
}
