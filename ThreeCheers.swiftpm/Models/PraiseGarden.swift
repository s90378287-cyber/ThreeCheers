import CoreGraphics
import Foundation

/// 한 달 뿌듯 정원에 피는 꽃 (12종).
/// 순서는 `PraiseGarden.flower(for:)` 의 달별 계산에 쓰이므로 바꾸지 않는다.
enum GardenFlower: String, CaseIterable, Identifiable {
    case cherry, sunflower, tulip, daisy, lavender, cosmos
    case hydrangea, zinnia, rose, dandelion, freesia, camellia

    var id: String { rawValue }

    var label: String {
        switch self {
        case .cherry: return "벚꽃"
        case .sunflower: return "해바라기"
        case .tulip: return "튤립"
        case .daisy: return "데이지"
        case .lavender: return "라벤더"
        case .cosmos: return "코스모스"
        case .hydrangea: return "수국"
        case .zinnia: return "백일홍"
        case .rose: return "장미"
        case .dandelion: return "민들레"
        case .freesia: return "프리지아"
        case .camellia: return "동백"
        }
    }

    /// 꽃 한 송이를 그리는 값. 꽃잎 수·길이·폭·모양·겹·중심·색 역할만 달리해 12가지로 보이게 한다.
    var style: GardenFlowerStyle {
        switch self {
        case .cherry:
            return GardenFlowerStyle(kind: .petals, petalCount: 5, petalLength: 7.4, petalWidth: 6.2,
                                     shape: .round, layers: 1, centerScale: 3.0, colorRole: .accentMid)
        case .sunflower:
            return GardenFlowerStyle(kind: .petals, petalCount: 12, petalLength: 8.2, petalWidth: 3.0,
                                     shape: .pointed, layers: 2, centerScale: 4.4, colorRole: .secondary)
        case .tulip:
            return GardenFlowerStyle(kind: .petals, petalCount: 3, petalLength: 8.6, petalWidth: 6.4,
                                     shape: .oval, layers: 1, centerScale: 2.6, colorRole: .secondary)
        case .daisy:
            return GardenFlowerStyle(kind: .petals, petalCount: 8, petalLength: 7.6, petalWidth: 2.8,
                                     shape: .pointed, layers: 1, centerScale: 3.2, colorRole: .accentBorder)
        case .lavender:
            return GardenFlowerStyle(kind: .spike, petalCount: 5, petalLength: 3.4, petalWidth: 6.2,
                                     shape: .round, layers: 1, centerScale: 2.0, colorRole: .accentMid)
        case .cosmos:
            return GardenFlowerStyle(kind: .petals, petalCount: 8, petalLength: 8.0, petalWidth: 4.0,
                                     shape: .oval, layers: 1, centerScale: 3.0, colorRole: .accentBorder)
        case .hydrangea:
            return GardenFlowerStyle(kind: .cluster, petalCount: 7, petalLength: 5.2, petalWidth: 5.2,
                                     shape: .round, layers: 1, centerScale: 2.2, colorRole: .accentMid)
        case .zinnia:
            return GardenFlowerStyle(kind: .petals, petalCount: 9, petalLength: 7.6, petalWidth: 4.4,
                                     shape: .oval, layers: 2, centerScale: 3.6, colorRole: .secondary)
        case .rose:
            return GardenFlowerStyle(kind: .petals, petalCount: 6, petalLength: 7.6, petalWidth: 5.8,
                                     shape: .round, layers: 3, centerScale: 3.8, colorRole: .accent)
        case .dandelion:
            return GardenFlowerStyle(kind: .petals, petalCount: 14, petalLength: 6.6, petalWidth: 2.2,
                                     shape: .pointed, layers: 1, centerScale: 2.4, colorRole: .accentBorder)
        case .freesia:
            return GardenFlowerStyle(kind: .spike, petalCount: 4, petalLength: 4.0, petalWidth: 5.6,
                                     shape: .round, layers: 1, centerScale: 2.0, colorRole: .secondary)
        case .camellia:
            return GardenFlowerStyle(kind: .petals, petalCount: 5, petalLength: 8.0, petalWidth: 6.8,
                                     shape: .round, layers: 2, centerScale: 3.6, colorRole: .accent)
        }
    }
}

/// 꽃잎 모양
enum GardenPetalShape {
    /// 둥근 타원
    case round
    /// 안쪽으로 좁힌 길쭉한 타원
    case oval
    /// 위·아래가 뾰족한 잎 모양
    case pointed
}

/// 꽃을 그리는 방식
enum GardenBlossomKind {
    /// 중심 둘레의 꽃잎 고리
    case petals
    /// 줄기를 따라 작은 꽃이 달린 이삭 (라벤더·프리지아)
    case spike
    /// 작은 꽃이 모인 송이 (수국)
    case cluster
}

/// 꽃잎 색 역할. 실제 색은 지금 테마의 토큰에서 고른다 (화면 쪽에서 `TCColor` 로 바꾼다).
enum GardenColorRole {
    case accentMid, secondary, accentBorder, accent
}

struct GardenFlowerStyle {
    let kind: GardenBlossomKind
    let petalCount: Int
    let petalLength: CGFloat
    let petalWidth: CGFloat
    let shape: GardenPetalShape
    let layers: Int
    /// 꽃 중심 반지름 (pt)
    let centerScale: CGFloat
    let colorRole: GardenColorRole
}

/// 그날 남긴 개수에 따른 꽃의 정도 (캘린더 배지 `DayBadgeLevel` 과 같은 0/1/2/3+ 단계)
enum GardenBloom: Int, CaseIterable {
    /// 기록 없음 — 잔디
    case none = 0
    /// 1개 — 꽃봉오리
    case bud = 1
    /// 2개 — 조금 핀 꽃
    case bloom = 2
    /// 3개 이상 — 활짝 핀 꽃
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

    /// 꽃 크기 비율
    var scale: CGFloat {
        switch self {
        case .none: return 0
        case .bud: return 0.6
        case .bloom: return 0.8
        case .full: return 1.0
        }
    }
}

/// 정원 그리드의 한 칸
struct PraiseGardenSpot: Identifiable, Equatable {
    /// 그리드 순서 (0부터)
    let index: Int
    /// 빈칸이면 nil
    let day: Date?
    /// 빈칸이면 0
    let dayNumber: Int
    let entryCount: Int

    var id: Int { index }
    var bloom: GardenBloom { GardenBloom(count: entryCount) }
    var isBlank: Bool { dayNumber == 0 }
}

/// 한 달 뿌듯 정원 계산 (순수 로직, 화면 없음). `DebugSelfTest` 에서 그대로 검사한다.
enum PraiseGarden {
    /// 그 달에 피는 꽃. (연, 월)로만 정해진다.
    ///
    /// - 달이 하나 늘면 꽃 순서도 하나씩 움직여 1월~12월 12달이 모두 다른 꽃이다.
    /// - 해가 바뀌면 시작 꽃이 7칸 밀려 같은 1월이라도 다른 꽃이다.
    /// - 실행마다 값이 달라지는 `Hasher` 는 쓰지 않는다 (앱을 다시 켜도, 기기를 바꿔도 같은 꽃).
    static func flower(for date: Date, calendar: Calendar = .praise) -> GardenFlower {
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let count = GardenFlower.allCases.count
        let seed = (year * 7 + (month - 1)) % count
        let index = seed >= 0 ? seed : seed + count
        return GardenFlower.allCases[index]
    }

    /// 그 달의 정원 칸 (일요일 시작 7칸씩, 1일 앞·마지막 줄 빈칸 포함).
    /// 기록은 그 달 것만 날짜별로 센다: 월 시작 <= createdAt < 다음 달 시작.
    static func spots(for month: Date, entries: [PraiseEntry], calendar: Calendar = .praise) -> [PraiseGardenSpot] {
        guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }

        let dayCounts = Dictionary(
            grouping: entries.filter { $0.createdAt >= interval.start && $0.createdAt < interval.end }
        ) { calendar.startOfDay(for: $0.createdAt) }
        .mapValues(\.count)

        var dayNumber = 0
        return MonthGrid.days(for: month, calendar: calendar).enumerated().map { index, day in
            guard let day else {
                return PraiseGardenSpot(index: index, day: nil, dayNumber: 0, entryCount: 0)
            }
            dayNumber += 1
            return PraiseGardenSpot(index: index, day: day, dayNumber: dayNumber, entryCount: dayCounts[day] ?? 0)
        }
    }

    /// "12월의 정원 · 해바라기"
    static func title(for month: Date, flower: GardenFlower, calendar: Calendar = .praise) -> String {
        "\(calendar.component(.month, from: month))월의 정원 · \(flower.label)"
    }

    /// 결산 기간에 맞춰 정원에 보여 줄 달.
    /// - 주간·월간: 그 기간이 시작하는 달
    /// - 연간: 그해 가장 많이 핀 달. 기록이 없으면 올해는 이번 달, 지난 해는 그해 1월
    static func month(
        for period: SummaryPeriod,
        interval: DateInterval,
        busiestMonthStart: Date?,
        calendar: Calendar = .praise,
        now: Date = .now
    ) -> Date {
        switch period {
        case .week, .month:
            return interval.start
        case .year:
            if let busiestMonthStart { return busiestMonthStart }
            if interval.start <= now && now < interval.end {
                return calendar.dateInterval(of: .month, for: now)?.start ?? interval.start
            }
            return interval.start
        }
    }
}
