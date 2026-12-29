import Foundation

// 앱·위젯이 함께 쓰는 달력과 날짜 표시 형식 (위젯 확장 타깃도 이 파일을 컴파일한다)

extension Calendar {
    /// 앱 전체에서 쓰는 달력: 그레고리력, 앱 언어 로캘(`L10n.locale`), 일요일 시작
    static var praise: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = L10n.locale
        calendar.firstWeekday = 1
        return calendar
    }
}

/// 날짜 표시 형식 모음 (앱 언어 로캘 `L10n.locale`: 한국어 "12월 16일 수요일", 영어 "Wednesday, December 16")
enum TCDateFormat {
    private static var locale: Locale { L10n.locale }

    /// 12월 16일 수요일
    static func dayWithWeekday(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().weekday(.wide).locale(locale))
    }

    /// 2026년 12월
    static func yearMonth(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.wide).locale(locale))
    }

    /// 12월 13일
    static func monthDay(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().locale(locale))
    }

    /// 2026년 3월 2일 월요일
    static func fullDate(_ date: Date) -> String {
        date.formatted(.dateTime.year().month().day().weekday(.wide).locale(locale))
    }

    /// 2026년
    static func year(_ date: Date) -> String {
        date.formatted(.dateTime.year().locale(locale))
    }

    /// 달 이름 (1~12): 한국어 "12월", 영어 "December". 문장 속에 쓴다.
    static func monthName(_ month: Int) -> String {
        let symbols = Calendar.praise.monthSymbols
        return symbols.indices.contains(month - 1) ? symbols[month - 1] : String(month)
    }

    /// 짧은 요일 이름 7개 (index 0 = 일요일, Calendar 의 weekday 1). 한국어 "일", 영어 "Sun".
    /// 캘린더·정원 요일 머리글, 결산 그래프 축이 함께 쓴다 (앱 안에서 고른 언어를 따른다).
    static var shortWeekdaySymbols: [String] {
        if let cached = weekdaySymbolsByCode[L10n.code] { return cached }
        let calendar = Calendar.praise
        return L10n.isKorean ? calendar.veryShortWeekdaySymbols : calendar.shortWeekdaySymbols
    }

    /// 언어별 요일 이름 (그래프 막대·축마다 불려서 한 번만 만든다. 언어가 바뀌면 다른 줄을 읽는다)
    private static let weekdaySymbolsByCode: [String: [String]] = {
        var result: [String: [String]] = [:]
        for code in ["ko", "en"] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = Locale(identifier: code)
            result[code] = code == "ko" ? calendar.veryShortWeekdaySymbols : calendar.shortWeekdaySymbols
        }
        return result
    }()

    /// 요일 머리글: `firstWeekday`(1 = 일요일)부터 7개
    static func weekdayHeaders(firstWeekday: Int) -> [String] {
        let symbols = shortWeekdaySymbols
        let start = max(0, min(6, firstWeekday - 1))
        return Array(symbols[start...] + symbols[..<start])
    }

    /// 날짜의 짧은 요일 이름 ("일" / "Sun")
    static func shortWeekday(of date: Date) -> String {
        let weekday = Calendar.praise.component(.weekday, from: date)
        let symbols = shortWeekdaySymbols
        return symbols.indices.contains(weekday - 1) ? symbols[weekday - 1] : ""
    }

    /// 짧은 달 이름 (그래프 축·작은 칸): 한국어 "12월", 영어 "Dec"
    static func shortMonthName(_ month: Int) -> String {
        let symbols = Calendar.praise.shortMonthSymbols
        return symbols.indices.contains(month - 1) ? symbols[month - 1] : String(month)
    }

    /// 오후 3:20
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(locale))
    }
}
