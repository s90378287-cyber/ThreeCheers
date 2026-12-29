import CoreGraphics
import Foundation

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
    /// 앱 화면이 쓰는 그 달의 꽃: 달마다 받은 꽃씨 (`MonthFlowerSeedStore`, 24종 중 무작위 · 한 번 정하면 그대로)
    static func seededFlower(for date: Date) -> GardenFlower {
        MonthFlowerSeedStore.shared.flower(for: date)
    }

    /// 예전 공식의 그 달 꽃 ((연, 월)로만 정해지는 처음 12종 순환). 꽃씨가 생기기 전 지난달에 쓰고, 자체 테스트가 확인한다.
    static func flower(for date: Date, calendar: Calendar = .praise) -> GardenFlower {
        GardenFlower.of(
            year: calendar.component(.year, from: date),
            month: calendar.component(.month, from: date)
        )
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
        String(localized: "\(TCDateFormat.monthName(calendar.component(.month, from: month)))의 정원 · \(flower.label)", bundle: .l10n, locale: L10n.locale)
    }

    /// 결산 기간에 맞춰 정원에 보여 줄 달.
    /// - 주간·월간: 그 기간이 시작하는 달
    /// - 분기·연간: 그 기간에 가장 많이 핀 달. 기록이 없으면 이번 기간은 이번 달, 지난 기간은 첫 달
    ///   (결산 화면은 분기·연간에 정원 대신 꽃다발을 보여 주지만, 계산은 그대로 둔다)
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
        case .quarter, .year:
            if let busiestMonthStart { return busiestMonthStart }
            if interval.start <= now && now < interval.end {
                return calendar.dateInterval(of: .month, for: now)?.start ?? interval.start
            }
            return interval.start
        }
    }
}
