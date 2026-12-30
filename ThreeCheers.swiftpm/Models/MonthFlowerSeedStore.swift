import Foundation
import Observation

/// 달마다 받는 꽃씨 (24종 중 하나).
///
/// - 이번 달에 처음 앱을 열 때(또는 첫 기록을 남길 때) 꽃씨 하나를 무작위로 뽑아 기기에 영구 저장한다.
///   한 번 정해진 달의 꽃은 다시 켜도, 기록을 지워도 바뀌지 않는다.
/// - 뽑을 때 최근 12개월에 받은 꽃과, 이번 바퀴에 이미 받은 꽃은 빼고 고른다.
///   24종을 한 바퀴 다 받으면 바퀴를 새로 시작한다.
/// - 꽃씨가 생기기 전의 지난달은 예전 공식(`GardenFlower.legacy`)의 꽃으로 굳혀 저장한다 (이미 보던 꽃 그대로).
/// - 아직 오지 않은 달은 저장하지 않는다 (그 달이 오면 뽑는다).
@Observable
final class MonthFlowerSeedStore {
    static let shared = MonthFlowerSeedStore()

    /// 저장 키 (UserDefaults)
    static let assignmentsKey = "ppudut.monthFlowers"
    static let cycleKey = "ppudut.monthFlowerCycle"
    static let arrivalKey = "ppudut.monthFlowerArrival"

    /// 아직 확인하지 않은 '꽃씨 도착' (이번 달 키, 예: "2026-12"). 확인하면 nil.
    private(set) var pendingArrival: String?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private var assignments: [String: String]
    @ObservationIgnored private var cycle: [String]

    init(defaults: UserDefaults = .standard, calendar: Calendar = .praise) {
        self.defaults = defaults
        self.calendar = calendar
        assignments = defaults.dictionary(forKey: Self.assignmentsKey) as? [String: String] ?? [:]
        cycle = defaults.stringArray(forKey: Self.cycleKey) ?? []
        pendingArrival = defaults.string(forKey: Self.arrivalKey)
    }

    // MARK: - 꽃 찾기

    /// "2026-12"
    func key(for date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }

    /// 저장된 꽃 (없으면 nil)
    func storedFlower(for monthStart: Date) -> GardenFlower? {
        assignments[key(for: monthStart)].flatMap(GardenFlower.init(rawValue:))
    }

    /// 그 달의 꽃. 지난달 · 이번 달은 정해서 저장하고, 아직 오지 않은 달은 저장하지 않고 예전 공식 꽃을 돌려준다.
    func flower(for date: Date, now: Date = .now) -> GardenFlower {
        if let stored = storedFlower(for: date) { return stored }
        let thisMonth = key(for: now)
        let target = key(for: date)
        let parts = calendar.dateComponents([.year, .month], from: date)
        let legacy = GardenFlower.legacy(year: parts.year ?? 0, month: parts.month ?? 1)
        if target < thisMonth {
            save(legacy, for: target, countInCycle: false)
            return legacy
        }
        if target == thisMonth {
            var generator = SystemRandomNumberGenerator()
            return drawSeed(for: date, using: &generator)
        }
        return legacy
    }

    /// 이번 달 꽃씨가 없으면 뽑는다 (앱을 열거나 앞으로 나올 때). 새로 뽑았으면 그 꽃.
    @discardableResult
    func prepareMonth(now: Date = .now) -> GardenFlower? {
        guard storedFlower(for: now) == nil else { return nil }
        var generator = SystemRandomNumberGenerator()
        return drawSeed(for: now, using: &generator)
    }

    /// 꽃씨 뽑기: 최근 12개월 · 이번 바퀴에 받은 꽃을 빼고 무작위. 저장하고 '꽃씨 도착'을 남긴다.
    @discardableResult
    func drawSeed<G: RandomNumberGenerator>(for date: Date, using generator: inout G) -> GardenFlower {
        let target = key(for: date)
        if let stored = assignments[target].flatMap(GardenFlower.init(rawValue:)) { return stored }
        let recent = recentFlowers(before: date, months: 12)
        var candidates = GardenFlower.allCases.filter { !recent.contains($0) && !cycle.contains($0.rawValue) }
        if candidates.isEmpty {
            // 24종을 한 바퀴 다 받았다 → 새 바퀴 (최근 12개월 꽃은 여전히 뺀다)
            cycle = []
            candidates = GardenFlower.allCases.filter { !recent.contains($0) }
        }
        let flower = candidates.randomElement(using: &generator) ?? .cherry
        save(flower, for: target, countInCycle: true)
        pendingArrival = target
        defaults.set(target, forKey: Self.arrivalKey)
        return flower
    }

    /// date 이전 months 개월 동안 받은 꽃
    func recentFlowers(before date: Date, months: Int) -> Set<GardenFlower> {
        var result: Set<GardenFlower> = []
        for back in 1...max(months, 1) {
            guard let earlier = calendar.date(byAdding: .month, value: -back, to: date) else { continue }
            // 아직 굳히지 않은 지난달은 예전 공식 꽃으로 굳혀 함께 뺀다 (지난달과 같은 꽃이 이어지지 않게)
            result.insert(flower(for: earlier, now: date))
        }
        return result
    }

    /// 이번 바퀴에 받은 꽃 (꽃씨 뽑기로 받은 것만)
    var cycleFlowers: [GardenFlower] { cycle.compactMap(GardenFlower.init(rawValue:)) }

    // MARK: - 꽃씨 도착 안내

    /// 아직 확인하지 않은 꽃씨 도착 (그 달과 꽃). 이번 달이 아니면 보여 주지 않는다.
    func arrival(now: Date = .now) -> (month: Int, flower: GardenFlower)? {
        guard let pendingArrival, pendingArrival == key(for: now),
              let flower = assignments[pendingArrival].flatMap(GardenFlower.init(rawValue:)) else { return nil }
        return (calendar.component(.month, from: now), flower)
    }

    /// '확인'을 누르면 닫는다
    func dismissArrival() {
        pendingArrival = nil
        defaults.removeObject(forKey: Self.arrivalKey)
    }

    /// '꽃씨 도착' 문구
    static func arrivalMessage(month: Int, flower: GardenFlower) -> String {
        // 한국어 조사(을/를)는 받침에 따라 문장을 따로 둔다 (영어는 둘 다 같은 번역)
        let name = flower.label
        return objectParticle(name) == "을"
            ? String(localized: "\(TCDateFormat.monthName(month))의 꽃씨 '\(name)'을 받았어요! 오늘부터 하나씩 틔워 볼까요?", bundle: .l10n, locale: L10n.locale)
            : String(localized: "\(TCDateFormat.monthName(month))의 꽃씨 '\(name)'를 받았어요! 오늘부터 하나씩 틔워 볼까요?", bundle: .l10n, locale: L10n.locale)
    }

    /// 받침이 있으면 '을', 없으면 '를'
    static func objectParticle(_ word: String) -> String {
        guard let last = word.unicodeScalars.last, (0xAC00...0xD7A3).contains(last.value) else { return "를" }
        return (last.value - 0xAC00) % 28 == 0 ? "를" : "을"
    }

    // MARK: - 저장

    private func save(_ flower: GardenFlower, for key: String, countInCycle: Bool) {
        assignments[key] = flower.rawValue
        defaults.set(assignments, forKey: Self.assignmentsKey)
        if countInCycle, !cycle.contains(flower.rawValue) {
            cycle.append(flower.rawValue)
            defaults.set(cycle, forKey: Self.cycleKey)
        }
    }
}
