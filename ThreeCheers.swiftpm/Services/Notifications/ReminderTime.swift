import Foundation

/// '기록 알림'의 시간 계산 도우미.
///
/// 화면·저장과 분리된 순수 계산이라 `DebugSelfTest` 에서도 그대로 검사한다.
/// (`UNUserNotificationCenter` 는 건드리지 않는다.)
enum ReminderTime {
    /// 기본 알림 시간: 밤 9시 30분
    static let defaultHour = 21
    static let defaultMinute = 30

    /// 매일 같은 시각에 울리는 알림에 쓰는 구성 요소
    static func dateComponents(hour: Int, minute: Int) -> DateComponents {
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        return components
    }

    /// 오늘 날짜에 그 시각을 붙인 Date (시간 선택 화면 표시용)
    static func date(
        hour: Int,
        minute: Int,
        calendar: Calendar = .praise,
        now: Date = .now
    ) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = hour
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? now
    }

    /// "오후 9:30"
    static func text(hour: Int, minute: Int, calendar: Calendar = .praise) -> String {
        date(hour: hour, minute: minute, calendar: calendar)
            .formatted(.dateTime.hour().minute().locale(Locale(identifier: "ko_KR")))
    }
}
