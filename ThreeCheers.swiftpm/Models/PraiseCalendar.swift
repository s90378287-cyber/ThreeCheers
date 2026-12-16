import Foundation

// 앱·위젯이 함께 쓰는 달력과 날짜 표시 형식 (위젯 확장 타깃도 이 파일을 컴파일한다)

extension Calendar {
    /// 앱 전체에서 쓰는 달력: 그레고리력, 한국어, 일요일 시작
    static var praise: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ko_KR")
        calendar.firstWeekday = 1
        return calendar
    }
}

/// 날짜 표시 형식 모음 (ko_KR)
enum TCDateFormat {
    private static let korean = Locale(identifier: "ko_KR")

    /// 12월 16일 수요일
    static func dayWithWeekday(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().weekday(.wide).locale(korean))
    }

    /// 2026년 12월
    static func yearMonth(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.wide).locale(korean))
    }

    /// 12월 13일
    static func monthDay(_ date: Date) -> String {
        date.formatted(.dateTime.month().day().locale(korean))
    }

    /// 2026년 3월 2일 월요일
    static func fullDate(_ date: Date) -> String {
        date.formatted(.dateTime.year().month().day().weekday(.wide).locale(korean))
    }

    /// 2026년
    static func year(_ date: Date) -> String {
        date.formatted(.dateTime.year().locale(korean))
    }

    /// 오후 3:20
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(korean))
    }
}
