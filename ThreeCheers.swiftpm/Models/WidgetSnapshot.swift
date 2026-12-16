import Foundation

/// 홈 화면 위젯이 읽는 작은 요약 (앱이 기록이 바뀔 때마다 App Group 폴더에 JSON 으로 남긴다).
///
/// - 위젯은 앱의 저장소(SwiftData)를 직접 열지 않고 이 요약만 읽는다.
/// - 모든 값은 저장된 실제 기록에서 센 값이다. 요약이 없으면 위젯은 0개로 보여 준다 (예시 기록 없음).
/// - 앱 확장 타깃(`PpudutWidget`)도 이 파일을 함께 컴파일한다 (ci/project.yml).
struct WidgetSnapshot: Codable, Equatable {
    /// 앱과 위젯이 함께 쓰는 App Group (Apple 개발자 계정에서 같은 이름으로 만들어야 실기기에서 동작)
    static let appGroupID = "group.com.ppudut.app"
    static let fileName = "widget-snapshot.json"

    /// 요약을 만든 시각
    var generatedAt: Date
    /// todayCount 가 가리키는 날의 0시
    var dayStart: Date
    var todayCount: Int
    /// 이번 달 1일 0시
    var monthStart: Date
    /// 날짜별 개수 (index 0 = 1일)
    var monthDayCounts: [Int]
    /// 1일 앞 빈칸 수 (일요일 시작)
    var leadingBlanks: Int
    /// 고른 테마 (`AppTheme.rawValue`)
    var themeRaw: String

    var monthTotal: Int { monthDayCounts.reduce(0, +) }
    var recordedDays: Int { monthDayCounts.filter { $0 > 0 }.count }

    func month(calendar: Calendar = .praise) -> Int { calendar.component(.month, from: monthStart) }

    func flower(calendar: Calendar = .praise) -> GardenFlower {
        GardenFlower.of(year: calendar.component(.year, from: monthStart), month: calendar.component(.month, from: monthStart))
    }

    /// 기록 목록으로 요약을 만든다
    static func make(entries: [PraiseEntry], themeRaw: String, now: Date = .now, calendar: Calendar = .praise) -> WidgetSnapshot {
        let dayStart = calendar.startOfDay(for: now)
        let month = calendar.dateInterval(of: .month, for: now) ?? DateInterval(start: dayStart, duration: 86_400)
        let dayCount = calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        var counts = Array(repeating: 0, count: dayCount)
        var today = 0
        for entry in entries where entry.createdAt >= month.start && entry.createdAt < month.end {
            let day = calendar.component(.day, from: entry.createdAt)
            if (1...dayCount).contains(day) { counts[day - 1] += 1 }
            if calendar.isDate(entry.createdAt, inSameDayAs: now) { today += 1 }
        }
        let weekday = calendar.component(.weekday, from: month.start)
        let blanks = (weekday - calendar.firstWeekday + 7) % 7
        return WidgetSnapshot(generatedAt: now, dayStart: dayStart, todayCount: today, monthStart: month.start,
                              monthDayCounts: counts, leadingBlanks: blanks, themeRaw: themeRaw)
    }

    /// 아무 기록이 없는 요약 (요약 파일이 아직 없을 때)
    static func empty(themeRaw: String = "lilac", now: Date = .now, calendar: Calendar = .praise) -> WidgetSnapshot {
        make(entries: [], themeRaw: themeRaw, now: now, calendar: calendar)
    }

    /// 위젯이 그리는 시각에 맞춘다: 날이 바뀌면 오늘 0개, 달이 바뀌면 새 달의 빈 정원
    func adjusted(to now: Date, calendar: Calendar = .praise) -> WidgetSnapshot {
        if !calendar.isDate(monthStart, equalTo: now, toGranularity: .month) {
            return .empty(themeRaw: themeRaw, now: now, calendar: calendar)
        }
        var copy = self
        if !calendar.isDate(dayStart, inSameDayAs: now) {
            copy.dayStart = calendar.startOfDay(for: now)
            copy.todayCount = 0
        }
        return copy
    }

    /// 오늘 개수에 맞춘 짧은 응원
    static func cheer(todayCount: Int) -> String {
        switch todayCount {
        case 0: return "오늘의 첫 뿌듯을 남겨 볼까요?"
        case 1: return "좋은 시작이에요!"
        case 2: return "오늘도 잘하고 있어요."
        default: return "오늘 정말 멋져요!"
        }
    }

    // MARK: - 파일

    /// App Group 폴더 안의 요약 파일. App Group 을 쓸 수 없으면(서명 없는 빌드 등) nil.
    static var sharedFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(fileName)
    }

    static func load() -> WidgetSnapshot? {
        guard let url = sharedFileURL, let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }

    /// App Group 폴더에 쓴다. 폴더가 없으면 false.
    @discardableResult
    func save() throws -> Bool {
        guard let url = Self.sharedFileURL else { return false }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        try encoder.encode(self).write(to: url, options: .atomic)
        return true
    }
}
