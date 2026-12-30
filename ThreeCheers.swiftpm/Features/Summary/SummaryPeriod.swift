import Foundation

/// 결산 기간: 주간 / 월간 / 분기 / 연간
enum SummaryPeriod: String, CaseIterable, Identifiable {
    case week
    case month
    case quarter
    case year

    var id: String { rawValue }

    /// 위쪽 선택 버튼 이름
    var title: String {
        switch self {
        case .week: return String(localized: "주간", bundle: .l10n, locale: L10n.locale)
        case .month: return String(localized: "월간", bundle: .l10n, locale: L10n.locale)
        case .quarter: return String(localized: "분기", bundle: .l10n, locale: L10n.locale)
        case .year: return String(localized: "연간", bundle: .l10n, locale: L10n.locale)
        }
    }

    /// 흐름 그래프 막대 단위: 연간은 달별, 나머지는 날별
    var granularity: PraiseStatistics.Granularity {
        self == .year ? .month : .day
    }

    /// 꽃다발을 보여 주는 기간 (분기·연간). 주간·월간은 한 달 뿌듯 정원.
    var showsBouquet: Bool { self == .quarter || self == .year }

    /// offset 0 = 이번 기간, -1 = 바로 앞 기간
    func interval(offset: Int, calendar: Calendar, now: Date = .now) -> DateInterval? {
        switch self {
        case .week:
            guard let anchor = calendar.date(byAdding: .weekOfYear, value: offset, to: now) else { return nil }
            return calendar.dateInterval(of: .weekOfYear, for: anchor)
        case .month:
            guard let anchor = calendar.date(byAdding: .month, value: offset, to: now) else { return nil }
            return calendar.dateInterval(of: .month, for: anchor)
        case .quarter:
            // Foundation 의 .quarter 단위는 믿기 어려워 달로 직접 계산한다 (1~3월, 4~6월, 7~9월, 10~12월)
            guard let thisMonth = calendar.dateInterval(of: .month, for: now)?.start else { return nil }
            let month = calendar.component(.month, from: thisMonth)
            let backToQuarterStart = -((month - 1) % 3)
            guard let quarterStart = calendar.date(byAdding: .month, value: backToQuarterStart + offset * 3, to: thisMonth),
                  let quarterEnd = calendar.date(byAdding: .month, value: 3, to: quarterStart)
            else { return nil }
            return DateInterval(start: quarterStart, end: quarterEnd)
        case .year:
            guard let anchor = calendar.date(byAdding: .year, value: offset, to: now) else { return nil }
            return calendar.dateInterval(of: .year, for: anchor)
        }
    }

    /// 이번 기간이면 "이번 주" 같은 이름, 아니면 nil
    func relativeName(offset: Int) -> String? {
        switch (self, offset) {
        case (.week, 0): return String(localized: "이번 주", bundle: .l10n, locale: L10n.locale)
        case (.week, -1): return String(localized: "지난주", bundle: .l10n, locale: L10n.locale)
        case (.month, 0): return String(localized: "이번 달", bundle: .l10n, locale: L10n.locale)
        case (.month, -1): return String(localized: "지난달", bundle: .l10n, locale: L10n.locale)
        case (.quarter, 0): return String(localized: "이번 분기", bundle: .l10n, locale: L10n.locale)
        case (.quarter, -1): return String(localized: "지난 분기", bundle: .l10n, locale: L10n.locale)
        case (.year, 0): return String(localized: "올해", bundle: .l10n, locale: L10n.locale)
        case (.year, -1): return String(localized: "작년", bundle: .l10n, locale: L10n.locale)
        default: return nil
        }
    }

    /// "12월 13일 ~ 12월 19일", "2026년 12월", "2026년 4분기", "2026년"
    func label(for interval: DateInterval, calendar: Calendar) -> String {
        switch self {
        case .week:
            let lastDay = calendar.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
            return "\(TCDateFormat.monthDay(interval.start)) ~ \(TCDateFormat.monthDay(lastDay))"
        case .month:
            return TCDateFormat.yearMonth(interval.start)
        case .quarter:
            let quarter = (calendar.component(.month, from: interval.start) - 1) / 3 + 1
            return String(localized: "\(TCDateFormat.year(interval.start)) \(quarter)분기", bundle: .l10n, locale: L10n.locale)
        case .year:
            return TCDateFormat.year(interval.start)
        }
    }
}
