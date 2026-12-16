import Foundation

/// 결산 기간: 주간 / 월간 / 연간
enum SummaryPeriod: String, CaseIterable, Identifiable {
    case week
    case month
    case year

    var id: String { rawValue }

    /// 위쪽 선택 버튼 이름
    var title: String {
        switch self {
        case .week: return "주간"
        case .month: return "월간"
        case .year: return "연간"
        }
    }

    var component: Calendar.Component {
        switch self {
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }

    /// 흐름 그래프 막대 단위: 연간은 달별, 나머지는 날별
    var granularity: PraiseStatistics.Granularity {
        self == .year ? .month : .day
    }

    /// offset 0 = 이번 기간, -1 = 바로 앞 기간
    func interval(offset: Int, calendar: Calendar, now: Date = .now) -> DateInterval? {
        guard let anchor = calendar.date(byAdding: component, value: offset, to: now) else { return nil }
        return calendar.dateInterval(of: component, for: anchor)
    }

    /// 이번 기간이면 "이번 주" 같은 이름, 아니면 nil
    func relativeName(offset: Int) -> String? {
        switch (self, offset) {
        case (.week, 0): return "이번 주"
        case (.week, -1): return "지난주"
        case (.month, 0): return "이번 달"
        case (.month, -1): return "지난달"
        case (.year, 0): return "올해"
        case (.year, -1): return "작년"
        default: return nil
        }
    }

    /// "12월 13일 ~ 12월 19일", "2026년 12월", "2026년"
    func label(for interval: DateInterval, calendar: Calendar) -> String {
        switch self {
        case .week:
            let lastDay = calendar.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
            return "\(TCDateFormat.monthDay(interval.start)) ~ \(TCDateFormat.monthDay(lastDay))"
        case .month:
            return TCDateFormat.yearMonth(interval.start)
        case .year:
            return TCDateFormat.year(interval.start)
        }
    }
}
