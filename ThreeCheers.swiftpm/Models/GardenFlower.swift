import CoreGraphics
import Foundation

/// 한 달 뿌듯 정원·꽃다발에 피는 꽃 (24종).
/// 앞 12종의 순서는 예전 달별 꽃 계산 `GardenFlower.legacy(year:month:)` 에 쓰이므로 바꾸지 않는다.
/// (벚꽃·튤립·해바라기·데이지·라벤더·코스모스·수국·백일홍·장미·민들레·카네이션·동백 + 새 12종)
/// 지금은 달마다 꽃씨를 무작위로 받아 저장한다 (`MonthFlowerSeedStore`).
enum GardenFlower: String, CaseIterable, Identifiable {
    case cherry, tulip, sunflower, daisy, lavender, cosmos
    case hydrangea, zinnia, rose, dandelion, carnation, camellia
    case freesia, forgetMeNot, lilyOfTheValley, magnolia, babysBreath, forsythia
    case anemone, peony, lotus, morningGlory, plumBlossom, canola

    var id: String { rawValue }

    /// 처음 12종 (예전 공식이 돌던 꽃)
    static let classic: [GardenFlower] = Array(allCases.prefix(12))

    /// 예전 달별 꽃 공식: (연 × 7 + 월 - 1) mod 12, 처음 12종 안에서.
    /// 꽃씨가 생기기 전의 지난달은 이 꽃으로 굳혀 저장한다 (이미 보던 꽃이 바뀌지 않게).
    static func legacy(year: Int, month: Int) -> GardenFlower {
        let count = classic.count
        let seed = (year * 7 + (month - 1)) % count
        let index = seed >= 0 ? seed : seed + count
        return classic[index]
    }

    /// 예전 이름 (자체 테스트·고정 값 확인용). 앱 화면은 `MonthFlowerSeedStore` 를 쓴다.
    static func of(year: Int, month: Int) -> GardenFlower { legacy(year: year, month: month) }

    var label: String {
        switch self {
        case .cherry: return String(localized: "벚꽃", bundle: .l10n, locale: L10n.locale)
        case .tulip: return String(localized: "튤립", bundle: .l10n, locale: L10n.locale)
        case .sunflower: return String(localized: "해바라기", bundle: .l10n, locale: L10n.locale)
        case .daisy: return String(localized: "데이지", bundle: .l10n, locale: L10n.locale)
        case .lavender: return String(localized: "라벤더", bundle: .l10n, locale: L10n.locale)
        case .cosmos: return String(localized: "코스모스", bundle: .l10n, locale: L10n.locale)
        case .hydrangea: return String(localized: "수국", bundle: .l10n, locale: L10n.locale)
        case .zinnia: return String(localized: "백일홍", bundle: .l10n, locale: L10n.locale)
        case .rose: return String(localized: "장미", bundle: .l10n, locale: L10n.locale)
        case .dandelion: return String(localized: "민들레", bundle: .l10n, locale: L10n.locale)
        case .carnation: return String(localized: "카네이션", bundle: .l10n, locale: L10n.locale)
        case .camellia: return String(localized: "동백", bundle: .l10n, locale: L10n.locale)
        case .freesia: return String(localized: "프리지아", bundle: .l10n, locale: L10n.locale)
        case .forgetMeNot: return String(localized: "물망초", bundle: .l10n, locale: L10n.locale)
        case .lilyOfTheValley: return String(localized: "은방울꽃", bundle: .l10n, locale: L10n.locale)
        case .magnolia: return String(localized: "목련", bundle: .l10n, locale: L10n.locale)
        case .babysBreath: return String(localized: "안개꽃", bundle: .l10n, locale: L10n.locale)
        case .forsythia: return String(localized: "개나리", bundle: .l10n, locale: L10n.locale)
        case .anemone: return String(localized: "아네모네", bundle: .l10n, locale: L10n.locale)
        case .peony: return String(localized: "작약", bundle: .l10n, locale: L10n.locale)
        case .lotus: return String(localized: "연꽃", bundle: .l10n, locale: L10n.locale)
        case .morningGlory: return String(localized: "나팔꽃", bundle: .l10n, locale: L10n.locale)
        case .plumBlossom: return String(localized: "매화", bundle: .l10n, locale: L10n.locale)
        case .canola: return String(localized: "유채꽃", bundle: .l10n, locale: L10n.locale)
        }
    }

    /// 꽃머리 모양이 위로 긴 꽃 (옆에서 본 컵·이삭). 정원 칸에서 줄기를 조금 짧게 그린다.
    var isTall: Bool { [.tulip, .lavender, .magnolia, .lilyOfTheValley, .freesia].contains(self) }
}

/// 그날 남긴 개수에 따른 꽃의 정도 (캘린더 배지 `DayBadgeLevel` 과 같은 0/1/2/3+ 단계)
enum GardenBloom: Int, CaseIterable {
    /// 기록 없음 — 흙·새싹·잔디
    case none = 0
    /// 1개 — 꽃봉오리
    case bud = 1
    /// 2개 — 조금 핀 꽃
    case bloom = 2
    /// 3개 이상 — 활짝 핀 꽃 + 반짝이
    case full = 3

    init(count: Int) {
        switch count {
        case ..<1: self = .none
        case 1: self = .bud
        case 2: self = .bloom
        default: self = .full
        }
    }

    var hasFlower: Bool { self != .none }
}

/// 정원 칸 하나에 그릴 식물. 개수만으로 정해지는 순수 값이라 자체 테스트에서 그대로 검사한다.
struct GardenPlantLook: Equatable {
    let bloom: GardenBloom
    /// 꽃머리 반지름 (정원 칸 40pt 기준). 봉오리 6.5 / 조금 핀 꽃 10 / 활짝 12.5 → 많을수록 조금 더 크게 (최대 14)
    let headRadius: CGFloat
    /// 꽃잎이 벌어진 정도 0~1 (봉오리 0)
    let openness: CGFloat
    /// 곁들여 피는 작은 꽃 수 (4~5개 1송이, 6개 이상 2송이)
    let companions: Int
    /// 반짝이 수 (3개 이상)
    let sparkles: Int

    init(count: Int) {
        bloom = GardenBloom(count: count)
        switch bloom {
        case .none:
            headRadius = 0; openness = 0; companions = 0; sparkles = 0
        case .bud:
            headRadius = 6.5; openness = 0; companions = 0; sparkles = 0
        case .bloom:
            headRadius = 10; openness = 0.62; companions = 0; sparkles = 0
        case .full:
            let extra = CGFloat(min(max(count - 3, 0), 3))
            headRadius = 12.5 + extra * 0.5
            openness = 1
            companions = count >= 6 ? 2 : (count >= 4 ? 1 : 0)
            sparkles = count >= 5 ? 3 : 2
        }
    }
}
