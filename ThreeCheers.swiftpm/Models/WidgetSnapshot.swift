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
    /// 오늘 남긴 뿌듯 문장 (최근 것부터 최대 3개, '오늘의 기록 3줄' 위젯용). 기기 안 App Group 폴더에만 남는다.
    var todayTexts: [String] = []
    /// `todayTexts` 와 같은 순서의 기본 빠른 칩 id (기본 칩으로 남긴 빠른 기록이 아니면 ""). 위젯이 지금 앱 언어로 바꿔 보여 준다
    var todayChipIDs: [String] = []
    /// 요약을 만든 앱 언어 ("ko" / "en"). 위젯 글자는 App Group 의 앱 언어 설정(`AppLanguage`)으로 그린다
    var languageCode: String? = nil
    /// 이번 달에 받은 꽃씨 (`GardenFlower.rawValue`). 없으면 예전 공식 꽃.
    var flowerRaw: String? = nil

    /// '오늘의 기록 3줄'에 보여 줄 문장 수
    static let todayTextLimit = 3

    var monthTotal: Int { monthDayCounts.reduce(0, +) }
    var recordedDays: Int { monthDayCounts.filter { $0 > 0 }.count }

    func month(calendar: Calendar = .praise) -> Int { calendar.component(.month, from: monthStart) }

    func flower(calendar: Calendar = .praise) -> GardenFlower {
        if let raw = flowerRaw, let seeded = GardenFlower(rawValue: raw) { return seeded }
        return GardenFlower.legacy(year: calendar.component(.year, from: monthStart), month: calendar.component(.month, from: monthStart))
    }

    /// 기록 목록으로 요약을 만든다
    static func make(entries: [PraiseEntry], themeRaw: String, flower: GardenFlower? = nil, now: Date = .now,
                     calendar: Calendar = .praise) -> WidgetSnapshot {
        let dayStart = calendar.startOfDay(for: now)
        let month = calendar.dateInterval(of: .month, for: now) ?? DateInterval(start: dayStart, duration: 86_400)
        let dayCount = calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        var counts = Array(repeating: 0, count: dayCount)
        var today = 0
        var todayEntries: [PraiseEntry] = []
        for entry in entries where entry.createdAt >= month.start && entry.createdAt < month.end {
            let day = calendar.component(.day, from: entry.createdAt)
            if (1...dayCount).contains(day) { counts[day - 1] += 1 }
            if calendar.isDate(entry.createdAt, inSameDayAs: now) {
                today += 1
                todayEntries.append(entry)
            }
        }
        let todayShown = todayEntries
            .sorted { $0.createdAt > $1.createdAt }
            .prefix(todayTextLimit)
        let texts = todayShown.map(\.displayContent)
        let chipIDs = todayShown.map { $0.builtInChipID ?? "" }
        let weekday = calendar.component(.weekday, from: month.start)
        let blanks = (weekday - calendar.firstWeekday + 7) % 7
        return WidgetSnapshot(generatedAt: now, dayStart: dayStart, todayCount: today, monthStart: month.start,
                              monthDayCounts: counts, leadingBlanks: blanks, themeRaw: themeRaw,
                              todayTexts: Array(texts), todayChipIDs: Array(chipIDs), languageCode: L10n.code,
                              flowerRaw: flower?.rawValue)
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
            copy.todayTexts = []
            copy.todayChipIDs = []
        }
        return copy
    }

    /// 위젯의 빠른 칩으로 하나 남겼을 때, 앱이 새 요약을 남기기 전까지 위젯이 바로 보여 줄 값
    func recording(content: String, chipID: String? = nil, at now: Date, calendar: Calendar = .praise) -> WidgetSnapshot {
        var copy = adjusted(to: now, calendar: calendar)
        copy.generatedAt = now
        copy.todayCount += 1
        let day = calendar.component(.day, from: now)
        if copy.monthDayCounts.indices.contains(day - 1) { copy.monthDayCounts[day - 1] += 1 }
        let ids = copy.todayChipIDs.count == copy.todayTexts.count ? copy.todayChipIDs : Array(repeating: "", count: copy.todayTexts.count)
        copy.todayTexts = Array(([content] + copy.todayTexts).prefix(Self.todayTextLimit))
        copy.todayChipIDs = Array(([chipID ?? ""] + ids).prefix(Self.todayTextLimit))
        return copy
    }

    /// 위젯에 보여 줄 오늘의 기록 줄. 기본 빠른 칩으로 남긴 줄은 지금 앱 언어 문구로, 직접 쓴 글은 그대로.
    var todayLines: [String] {
        todayTexts.enumerated().map { index, text in
            guard todayChipIDs.indices.contains(index), !todayChipIDs[index].isEmpty,
                  let title = QuickPraiseChip.currentBuiltInTitle(id: todayChipIDs[index]) else { return text }
            return title
        }
    }

    /// 이번 달 기록이 가장 많은 날의 개수 (이달의 꽃 크기)
    var bestDayCount: Int { monthDayCounts.max() ?? 0 }

    /// 오늘 개수에 맞춘 짧은 응원 (홈의 3칸과 같은 리듬)
    static func cheer(todayCount: Int) -> String {
        switch todayCount {
        case ..<1: return String(localized: "오늘의 첫 뿌듯을 남겨 볼까요?", bundle: .l10n, locale: L10n.locale)
        case 1: return String(localized: "좋은 시작이에요! 두 칸 남았어요.", bundle: .l10n, locale: L10n.locale)
        case 2: return String(localized: "한 칸만 더 채워 봐요.", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "오늘의 3칸을 다 채웠어요!", bundle: .l10n, locale: L10n.locale)
        }
    }

    // MARK: - 파일

    /// App Group 폴더 안의 요약 파일. App Group 을 쓸 수 없으면(서명 없는 빌드 등) nil.
    static var sharedFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(fileName)
    }

    static func load(from fileURL: URL? = sharedFileURL) -> WidgetSnapshot? {
        guard let url = fileURL, let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try? decoder.decode(WidgetSnapshot.self, from: data)
    }

    /// App Group 폴더에 쓴다. 폴더가 없으면 false.
    @discardableResult
    func save(to fileURL: URL? = sharedFileURL) throws -> Bool {
        guard let url = fileURL else { return false }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        try encoder.encode(self).write(to: url, options: .atomic)
        return true
    }
}

extension WidgetSnapshot {
    private enum CodingKeys: String, CodingKey {
        case generatedAt, dayStart, todayCount, monthStart, monthDayCounts, leadingBlanks, themeRaw, todayTexts, flowerRaw
        case todayChipIDs, languageCode
    }

    /// 예전 앱이 남긴 요약(todayTexts 없음)도 읽는다
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        generatedAt = try container.decode(Date.self, forKey: .generatedAt)
        dayStart = try container.decode(Date.self, forKey: .dayStart)
        todayCount = try container.decode(Int.self, forKey: .todayCount)
        monthStart = try container.decode(Date.self, forKey: .monthStart)
        monthDayCounts = try container.decode([Int].self, forKey: .monthDayCounts)
        leadingBlanks = try container.decode(Int.self, forKey: .leadingBlanks)
        themeRaw = try container.decode(String.self, forKey: .themeRaw)
        todayTexts = try container.decodeIfPresent([String].self, forKey: .todayTexts) ?? []
        flowerRaw = try container.decodeIfPresent(String.self, forKey: .flowerRaw)
        todayChipIDs = try container.decodeIfPresent([String].self, forKey: .todayChipIDs) ?? []
        languageCode = try container.decodeIfPresent(String.self, forKey: .languageCode)
    }
}
