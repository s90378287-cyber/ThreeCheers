import Foundation

/// 결산 화면에서 쓰는 집계. 저장된 실제 기록만으로 계산한다 (예시·가짜 데이터 없음).
///
/// 화면과 분리된 순수 계산이라 DEBUG 자체 점검(`DebugSelfTest`)에서도 그대로 검사한다.
struct PraiseStatistics {
    /// 흐름 그래프의 막대 하나가 나타내는 단위
    enum Granularity {
        case day
        case month
    }

    /// 흐름 그래프의 막대 하나 (하루 또는 한 달)
    struct Bucket: Identifiable, Equatable {
        let start: Date
        let count: Int
        var id: Date { start }
    }

    /// 카테고리별 개수. 기본 카테고리(`category`) · 나만의 카테고리(`customCategory`) · 둘 다 nil 이면 "미분류".
    struct CategoryCount: Identifiable, Equatable {
        /// 기본은 rawValue, 나만의 카테고리는 "c-xxxxxxxx", 미분류는 "uncategorized"
        let id: String
        /// 기본 카테고리일 때만
        let category: PraiseCategory?
        /// 나만의 카테고리일 때만 (숨긴 것도 포함 — 예전 기록은 그대로 센다)
        let customCategory: CustomCategory?
        let count: Int

        init(category: PraiseCategory?, count: Int) {
            self.id = category?.rawValue ?? "uncategorized"
            self.category = category
            self.customCategory = nil
            self.count = count
        }

        init(customCategory: CustomCategory, count: Int) {
            self.id = customCategory.id
            self.category = nil
            self.customCategory = customCategory
            self.count = count
        }

        var label: String {
            category?.label ?? customCategory?.title ?? String(localized: "미분류", bundle: .l10n, locale: L10n.locale)
        }
        /// 나만의 카테고리 색 자리 (`TCColor.categoryTint`). 기본·미분류는 nil.
        var tintIndex: Int? { customCategory?.tintIndex }
        var systemImage: String? { category?.systemImage ?? customCategory?.symbol }
        var isUncategorized: Bool { category == nil && customCategory == nil }
    }

    /// 기록한 시간대
    enum TimeOfDay: Int, CaseIterable, Identifiable {
        case dawn, morning, afternoon, evening, night

        var id: Int { rawValue }

        var label: String {
            switch self {
            case .dawn: return String(localized: "새벽", bundle: .l10n, locale: L10n.locale)
            case .morning: return String(localized: "오전", bundle: .l10n, locale: L10n.locale)
            case .afternoon: return String(localized: "오후", bundle: .l10n, locale: L10n.locale)
            case .evening: return String(localized: "저녁", bundle: .l10n, locale: L10n.locale)
            case .night: return String(localized: "밤", bundle: .l10n, locale: L10n.locale)
            }
        }

        var hours: String {
            switch self {
            case .dawn: return String(localized: "0~6시", bundle: .l10n, locale: L10n.locale)
            case .morning: return String(localized: "6~12시", bundle: .l10n, locale: L10n.locale)
            case .afternoon: return String(localized: "12~18시", bundle: .l10n, locale: L10n.locale)
            case .evening: return String(localized: "18~22시", bundle: .l10n, locale: L10n.locale)
            case .night: return String(localized: "22~24시", bundle: .l10n, locale: L10n.locale)
            }
        }

        static func of(hour: Int) -> TimeOfDay {
            switch hour {
            case 0..<6: return .dawn
            case 6..<12: return .morning
            case 12..<18: return .afternoon
            case 18..<22: return .evening
            default: return .night
            }
        }
    }

    /// 그래프 축의 짧은 요일 이름 (index 0 = 일요일, Calendar 의 weekday 1). 한국어 "일", 영어 "Sun"
    static var weekdayLabels: [String] { TCDateFormat.shortWeekdaySymbols }

    /// 문장 속 요일 이름 (index 0 = 일요일). 한국어 "일요일", 영어 "Sunday"
    static var weekdayNames: [String] { Calendar.praise.weekdaySymbols }

    let interval: DateInterval
    let granularity: Granularity
    let calendar: Calendar
    /// 기간 안의 기록 (최신순)
    let entries: [PraiseEntry]
    /// 그날 0시 → 그날 기록 수
    let dayCounts: [Date: Int]
    /// 기간 처음부터 끝까지 빠짐없이 (기록이 없으면 0)
    let buckets: [Bucket]
    /// 많은 순. 같으면 기본 카테고리 순서 → 나만의 카테고리(만든 순서, 숨긴 것 포함) → 미분류. 0건은 넣지 않는다.
    let categories: [CategoryCount]
    /// index 0 = 일요일
    let weekdayCounts: [Int]
    /// TimeOfDay 순서대로
    let timeOfDayCounts: [Int]
    /// 기간 중 오늘까지 지난 날 수 (미래는 세지 않음)
    let elapsedDays: Int
    /// 기간 안에서 하루도 빠짐없이 이어서 기록한 가장 긴 날 수
    let longestStreak: Int

    init(
        entries allEntries: [PraiseEntry],
        interval: DateInterval,
        granularity: Granularity,
        calendar: Calendar,
        now: Date = .now,
        customCategories: [CustomCategory] = CustomCategoryStore.shared.categories
    ) {
        self.interval = interval
        self.granularity = granularity
        self.calendar = calendar

        // DateInterval.contains 는 끝 시각도 포함하므로 직접 [start, end) 로 거른다.
        let inPeriod = allEntries
            .filter { $0.createdAt >= interval.start && $0.createdAt < interval.end }
            .sorted { $0.createdAt > $1.createdAt }
        entries = inPeriod

        let dayCounts = Dictionary(grouping: inPeriod) { calendar.startOfDay(for: $0.createdAt) }
            .mapValues(\.count)
        self.dayCounts = dayCounts

        // 흐름 그래프 막대
        let bucketComponent: Calendar.Component = granularity == .day ? .day : .month
        let bucketCounts = Dictionary(grouping: inPeriod) { entry in
            calendar.dateInterval(of: bucketComponent, for: entry.createdAt)?.start ?? entry.createdAt
        }
        .mapValues(\.count)
        var buckets: [Bucket] = []
        var cursor = interval.start
        while cursor < interval.end {
            buckets.append(Bucket(start: cursor, count: bucketCounts[cursor] ?? 0))
            guard let next = calendar.date(byAdding: bucketComponent, value: 1, to: cursor), next > cursor else { break }
            cursor = next
        }
        self.buckets = buckets

        // 카테고리
        var categories: [CategoryCount] = PraiseCategory.allCases.compactMap { category in
            let count = inPeriod.filter { $0.category == category }.count
            return count > 0 ? CategoryCount(category: category, count: count) : nil
        }
        // 나만의 카테고리 (숨긴 것도 예전 기록은 센다)
        let customCounts = Dictionary(grouping: inPeriod.filter { $0.category == nil }.compactMap(\.customCategoryID)) { $0 }
            .mapValues(\.count)
        var resolvedCustom = 0
        for custom in customCategories {
            guard let count = customCounts[custom.id], count > 0 else { continue }
            categories.append(CategoryCount(customCategory: custom, count: count))
            resolvedCustom += count
        }
        // 카테고리가 없거나, 나만의 카테고리 id 를 목록에서 찾지 못한 기록은 미분류
        let uncategorized = inPeriod.filter { $0.category == nil }.count - resolvedCustom
        if uncategorized > 0 {
            categories.append(CategoryCount(category: nil, count: uncategorized))
        }
        // 안정 정렬: 개수가 같으면 원래 순서(카테고리 순서, 미분류는 마지막)를 지킨다.
        self.categories = categories.enumerated()
            .sorted { $0.element.count != $1.element.count ? $0.element.count > $1.element.count : $0.offset < $1.offset }
            .map(\.element)

        // 요일·시간대
        var weekdays = Array(repeating: 0, count: 7)
        var times = Array(repeating: 0, count: TimeOfDay.allCases.count)
        for entry in inPeriod {
            let weekday = calendar.component(.weekday, from: entry.createdAt)
            weekdays[(weekday - 1) % 7] += 1
            times[TimeOfDay.of(hour: calendar.component(.hour, from: entry.createdAt)).rawValue] += 1
        }
        weekdayCounts = weekdays
        timeOfDayCounts = times

        // 지난 날 수
        if now >= interval.end {
            elapsedDays = calendar.dateComponents([.day], from: interval.start, to: interval.end).day ?? 0
        } else if now < interval.start {
            elapsedDays = 0
        } else {
            let days = calendar.dateComponents([.day], from: interval.start, to: calendar.startOfDay(for: now)).day ?? 0
            elapsedDays = days + 1
        }

        longestStreak = Self.longestRun(of: Array(dayCounts.keys), calendar: calendar)
    }

    // MARK: - 요약 값

    var total: Int { entries.count }
    var isEmpty: Bool { entries.isEmpty }
    var recordedDays: Int { dayCounts.count }

    /// 기록한 날 하루 평균 개수
    var averagePerRecordedDay: Double {
        recordedDays == 0 ? 0 : Double(total) / Double(recordedDays)
    }

    /// 가장 많이 기록한 막대 (같으면 앞쪽). 기록이 없으면 nil.
    var busiestBucket: Bucket? {
        buckets.reduce(nil as Bucket?) { best, bucket in
            guard bucket.count > 0 else { return best }
            guard let best else { return bucket }
            return bucket.count > best.count ? bucket : best
        }
    }

    /// 가장 많이 남긴 카테고리 (미분류 제외, 나만의 카테고리 포함)
    var topCategory: CategoryCount? {
        categories.first { !$0.isUncategorized }
    }

    /// 가장 자주 기록한 요일 index (0 = 일요일). 같으면 앞쪽.
    var topWeekdayIndex: Int? {
        Self.indexOfMax(weekdayCounts)
    }

    var topTimeOfDay: TimeOfDay? {
        Self.indexOfMax(timeOfDayCounts).flatMap(TimeOfDay.init(rawValue:))
    }

    /// 기간 안의 첫 기록
    var firstEntry: PraiseEntry? { entries.last }

    // MARK: - 계산 도우미

    static func longestRun(of days: [Date], calendar: Calendar) -> Int {
        let sorted = Set(days.map { calendar.startOfDay(for: $0) }).sorted()
        var longest = 0
        var current = 0
        var previous: Date?
        for day in sorted {
            if let previous, let expected = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(expected, inSameDayAs: day) {
                current += 1
            } else {
                current = 1
            }
            longest = max(longest, current)
            previous = day
        }
        return longest
    }

    private static func indexOfMax(_ values: [Int]) -> Int? {
        var bestIndex: Int?
        for (index, value) in values.enumerated() where value > 0 {
            if let current = bestIndex, values[current] >= value { continue }
            bestIndex = index
        }
        return bestIndex
    }
}
