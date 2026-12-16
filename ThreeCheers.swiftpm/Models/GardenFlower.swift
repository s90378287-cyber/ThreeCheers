import CoreGraphics
import Foundation

/// 한 달 뿌듯 정원·꽃다발에 피는 꽃 (12종).
/// 순서는 달별 꽃 계산 `GardenFlower.of(year:month:)` 에 쓰이므로 바꾸지 않는다.
/// (지침 순서: 벚꽃·튤립·해바라기·데이지·라벤더·코스모스·수국·백일홍·장미·민들레·카네이션·동백)
enum GardenFlower: String, CaseIterable, Identifiable {
    case cherry, tulip, sunflower, daisy, lavender, cosmos
    case hydrangea, zinnia, rose, dandelion, carnation, camellia

    var id: String { rawValue }

    /// 그 달에 피는 꽃. (연, 월)로만 정해진다: (연 × 7 + 월 - 1) mod 12.
    /// - 달이 하나 늘면 꽃 순서도 하나씩 움직여 1월~12월 12달이 모두 다른 꽃이다.
    /// - 해가 바뀌면 시작 꽃이 7칸 밀려 같은 1월이라도 다른 꽃이다.
    /// - 실행마다 값이 달라지는 `Hasher` 는 쓰지 않는다 (앱을 다시 켜도, 기기·위젯에서도 같은 꽃).
    static func of(year: Int, month: Int) -> GardenFlower {
        let count = allCases.count
        let seed = (year * 7 + (month - 1)) % count
        let index = seed >= 0 ? seed : seed + count
        return allCases[index]
    }

    var label: String {
        switch self {
        case .cherry: return "벚꽃"
        case .tulip: return "튤립"
        case .sunflower: return "해바라기"
        case .daisy: return "데이지"
        case .lavender: return "라벤더"
        case .cosmos: return "코스모스"
        case .hydrangea: return "수국"
        case .zinnia: return "백일홍"
        case .rose: return "장미"
        case .dandelion: return "민들레"
        case .carnation: return "카네이션"
        case .camellia: return "동백"
        }
    }

    /// 꽃머리 모양이 위로 긴 꽃 (옆에서 본 컵·이삭). 정원 칸에서 줄기를 조금 짧게 그린다.
    var isTall: Bool { self == .tulip || self == .lavender }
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
