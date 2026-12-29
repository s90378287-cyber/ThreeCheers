import Foundation

/// 월 달력 그리드 계산 (UI와 분리된 순수 로직)
enum MonthGrid {
    /// 해당 월의 칸 목록. 1일 앞의 빈칸은 nil.
    /// 결과 길이는 7의 배수로 맞춘다.
    static func days(for month: Date, calendar: Calendar) -> [Date?] {
        guard
            let monthInterval = calendar.dateInterval(of: .month, for: month),
            let dayRange = calendar.range(of: .day, in: .month, for: month)
        else { return [] }

        let firstDay = monthInterval.start
        let firstWeekday = calendar.component(.weekday, from: firstDay)
        let leadingBlanks = (firstWeekday - calendar.firstWeekday + 7) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for offset in 0..<dayRange.count {
            cells.append(calendar.date(byAdding: .day, value: offset, to: firstDay))
        }
        while cells.count % 7 != 0 {
            cells.append(nil)
        }
        return cells
    }

    /// 요일 머리글 (한국어 "일 월 화 …", 영어 "Sun Mon Tue …"), firstWeekday 기준으로 정렬.
    /// 이름은 넘겨받은 달력의 로캘이 아니라 지금 앱 언어(`TCDateFormat.shortWeekdaySymbols`)로 정한다
    /// (저장소의 달력은 앱을 켤 때 만들어져 앱 안에서 언어를 바꿔도 로캘이 그대로라서).
    static func weekdaySymbols(calendar: Calendar) -> [String] {
        TCDateFormat.weekdayHeaders(firstWeekday: calendar.firstWeekday)
    }
}
