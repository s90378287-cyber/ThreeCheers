import Foundation

/// '하루 세 번, 나를 칭찬하기' 규칙 (순수 계산, 화면 없음).
///
/// 홈의 '오늘의 뿌듯 3칸', 3칸을 다 채웠을 때의 축하 카드, 위젯의 `N/3` 표시가 모두 이 값을 쓴다.
/// 꽃 성장 단계(`GardenBloom` 0·1·2·3+)·캘린더 배지(`DayBadgeLevel`)와 같은 리듬이다.
/// 4개 이상 기록하는 것은 막지 않는다 — 3칸은 다 찬 채로 두고, 나머지는 오늘 목록에서 보인다.
/// 위젯 확장도 함께 컴파일하므로(`ci/project.yml`) 앱 전용 타입을 쓰지 않는다.
enum DailyCheerGoal {
    /// 하루 칸 수
    static let target = 3

    /// 마지막으로 3칸 축하를 보여 준 날("yyyy-MM-dd"). `@AppStorage` 키.
    static let celebratedDayKey = "lastThreeCheersCelebratedDay"

    // MARK: - 칸·카운터

    /// 채운 칸 수 (0...3)
    static func filled(_ count: Int) -> Int {
        min(max(count, 0), target)
    }

    static func isComplete(_ count: Int) -> Bool {
        count >= target
    }

    /// 카운터 "N/3"
    static func counterText(_ count: Int) -> String {
        "\(filled(count))/\(target)"
    }

    /// 3개를 넘었을 때만 덧붙이는 작은 글 "오늘 N개"
    static func extraText(_ count: Int) -> String? {
        count > target ? String(localized: "오늘 \(count)개", bundle: .l10n, locale: L10n.locale) : nil
    }

    /// 화면 읽기용 카운터 설명. 예) "3칸 중 2칸 채웠어요", "3칸 모두 채웠어요, 오늘 5개"
    static func counterAccessibilityValue(_ count: Int) -> String {
        let main = isComplete(count)
            ? String(localized: "\(target)칸 모두 채웠어요", bundle: .l10n, locale: L10n.locale)
            : String(localized: "\(target)칸 중 \(filled(count))칸 채웠어요", bundle: .l10n, locale: L10n.locale)
        if let extra = extraText(count) { return main + ", " + extra }
        return main
    }

    /// 오늘 기록을 남긴 순서(오래된 것부터)대로 3칸에 넣는다. 빈 칸은 nil.
    static func slotEntries(_ todayEntries: [PraiseEntry]) -> [PraiseEntry?] {
        let ordered = todayEntries.sorted { $0.createdAt < $1.createdAt }.prefix(target)
        return (0..<target).map { $0 < ordered.count ? ordered[ordered.startIndex + $0] : nil }
    }

    /// 칸 하나의 화면 읽기 문구. index 는 0부터.
    static func slotAccessibilityLabel(index: Int, content: String?) -> String {
        guard let content else { return String(localized: "빈 칸", bundle: .l10n, locale: L10n.locale) }
        return String(localized: "오늘의 칭찬 \(index + 1)번째: \(content)", bundle: .l10n, locale: L10n.locale)
    }

    /// 3칸 카드 아래 한 줄 안내
    static func hint(_ count: Int) -> String {
        switch count {
        case ..<1: return String(localized: "세 칸을 채우면 오늘의 꽃이 활짝 피어요.", bundle: .l10n, locale: L10n.locale)
        case 1: return String(localized: "봉오리가 맺혔어요. 두 칸 남았어요.", bundle: .l10n, locale: L10n.locale)
        case 2: return String(localized: "꽃이 반쯤 피었어요. 한 칸만 더!", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "오늘의 꽃이 활짝 피었어요.", bundle: .l10n, locale: L10n.locale)
        }
    }

    // MARK: - 축하

    /// 축하 애니메이션·햅틱을 보여 줄지: 3칸이 찼고, 오늘 아직 축하하지 않았을 때만 (하루 한 번)
    static func shouldCelebrate(count: Int, lastCelebratedDay: String, today: String) -> Bool {
        isComplete(count) && lastCelebratedDay != today
    }

    /// "yyyy-MM-dd" (그 달력 기준 날짜. 시간대가 바뀌어도 같은 날은 같은 글자)
    static func dayKey(_ date: Date, calendar: Calendar = .praise) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// 축하 문구 다섯 가지 (첫 문구에 그 달 꽃 이름이 들어간다)
    static func celebrationMessages(flowerName: String) -> [String] {
        [
            // 한국어 조사(이/가)는 받침에 따라 문장을 따로 둔다 (영어는 둘 다 같은 번역)
            subjectParticle(flowerName) == "이"
                ? String(localized: "오늘도 나를 세 번 칭찬했어요. \(flowerName)이 활짝 피었어요.", bundle: .l10n, locale: L10n.locale)
                : String(localized: "오늘도 나를 세 번 칭찬했어요. \(flowerName)가 활짝 피었어요.", bundle: .l10n, locale: L10n.locale),
            String(localized: "3/3! 오늘만큼은 나를 충분히 안아 준 하루예요.", bundle: .l10n, locale: L10n.locale),
            String(localized: "세 번의 칭찬, 그만큼 잘하고 있어요.", bundle: .l10n, locale: L10n.locale),
            String(localized: "오늘의 뿌듯이 가득 찼어요. 내일의 나도 기대돼요.", bundle: .l10n, locale: L10n.locale),
            String(localized: "작은 칭찬 세 개가 오늘을 든든하게 만들었어요.", bundle: .l10n, locale: L10n.locale),
        ]
    }

    /// 하루마다 하나를 고른다. 같은 날에는 앱을 다시 열어도 같은 문구.
    static func celebrationMessage(flowerName: String, date: Date, calendar: Calendar = .praise) -> String {
        let messages = celebrationMessages(flowerName: flowerName)
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let year = calendar.component(.year, from: date)
        return messages[(dayOfYear + year) % messages.count]
    }

    /// 받침이 있으면 '이', 없으면 '가'
    static func subjectParticle(_ word: String) -> String {
        guard let last = word.unicodeScalars.last, (0xAC00...0xD7A3).contains(last.value) else { return "가" }
        return (last.value - 0xAC00) % 28 == 0 ? "가" : "이"
    }

    // MARK: - 꽃 단계 범례

    /// 범례 한 칸: 그날 개수와 꽃 단계 이름
    struct Stage: Hashable {
        let count: Int
        let label: String
    }

    /// 꽃 성장 단계 범례 (개수 · 이름). `GardenBloom(count:)` 0·1·2·3 과 같은 순서.
    static var stageLegend: [Stage] {
        [
            Stage(count: 0, label: String(localized: "흙", bundle: .l10n, locale: L10n.locale)),
            Stage(count: 1, label: String(localized: "봉오리", bundle: .l10n, locale: L10n.locale)),
            Stage(count: 2, label: String(localized: "반쯤", bundle: .l10n, locale: L10n.locale)),
            Stage(count: 3, label: String(localized: "활짝", bundle: .l10n, locale: L10n.locale)),
        ]
    }

    /// "0 흙 · 1 봉오리 · 2 반쯤 · 3 활짝"
    static var stageLegendLine: String {
        stageLegend.map { "\($0.count) \($0.label)" }.joined(separator: " · ")
    }
}
