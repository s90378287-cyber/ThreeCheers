import Foundation
import Observation

/// 화면들이 공유하는 칭찬 기록 상태.
/// View는 저장소 구현을 모르고 이 Store만 사용한다.
/// 사용법: `@Environment(PraiseStore.self) private var store`
@Observable
final class PraiseStore {
    private(set) var entries: [PraiseEntry] = []
    /// 저장·삭제 실패 시 사용자에게 보여 줄 메시지
    var errorMessage: String?

    /// 홈의 "그때의 뿌듯"에 보여 줄 예전 기록. 앱을 열 때 한 번 무작위로 고른다.
    /// 기록이 `pastPraiseRule.minimumEntries`(30개) 미만이면 nil.
    private(set) var pastPraise: PraiseEntry?
    /// 마지막으로 예전 기록을 고른 날
    private var pastPraisePickedAt: Date?

    private let repository: any PraiseRepository
    let calendar: Calendar
    private let pastPraiseRule: PastPraiseRule

    init(
        repository: any PraiseRepository,
        calendar: Calendar = .praise,
        pastPraiseRule: PastPraiseRule = .standard
    ) {
        self.repository = repository
        self.calendar = calendar
        self.pastPraiseRule = pastPraiseRule
        reload()
        pickPastPraise()
    }

    /// 기록이 앱 종료 후에도 남는지 여부
    var isPersistent: Bool { repository.isPersistent }

    // MARK: - 읽기

    var todayEntries: [PraiseEntry] { entries(on: .now) }

    func entries(on date: Date) -> [PraiseEntry] {
        entries.filter { calendar.isDate($0.createdAt, inSameDayAs: date) }
    }

    func entries(in interval: DateInterval) -> [PraiseEntry] {
        entries.filter { interval.contains($0.createdAt) }
    }

    func hasEntries(on date: Date) -> Bool {
        entries.contains { calendar.isDate($0.createdAt, inSameDayAs: date) }
    }

    /// 그날 남긴 기록 수. 캘린더 배지의 크기를 정하는 데 쓴다.
    func entryCount(on date: Date) -> Int {
        entries.reduce(0) { $0 + (calendar.isDate($1.createdAt, inSameDayAs: date) ? 1 : 0) }
    }

    // MARK: - 쓰기

    func reload() {
        do {
            entries = try repository.fetchAll().sorted { $0.createdAt > $1.createdAt }
        } catch {
            errorMessage = error.localizedDescription
        }
        // 보여 주던 예전 기록을 지웠다면 다른 기록으로 바꾼다 (조건이 안 되면 숨김).
        if let shown = pastPraise {
            if let updated = entries.first(where: { $0.id == shown.id }) {
                pastPraise = updated
            } else {
                pickPastPraise()
            }
        }
    }

    /// 예전 기록 하나를 무작위로 고른다. 앱을 열 때 한 번 부른다.
    func pickPastPraise() {
        pastPraise = pastPraiseRule.candidates(from: entries, calendar: calendar).randomElement()
        pastPraisePickedAt = .now
    }

    /// 앱이 다시 앞으로 나왔을 때 부른다. 마지막으로 고른 날과 날짜가 바뀌었으면 새로 고른다.
    /// (iPhone 은 앱을 닫아도 메모리에 남아 있을 때가 많아서, 다음 날 열면 "처음 연 것"으로 본다.)
    func refreshPastPraiseIfNewDay() {
        if let pickedAt = pastPraisePickedAt, calendar.isDateInToday(pickedAt) { return }
        pickPastPraise()
    }

    /// 새 칭찬을 저장한다. 성공하면 true.
    @discardableResult
    func add(content: String, category: PraiseCategory?, source: EntrySource = .text, transcript: String? = nil) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let entry = PraiseEntry(
            content: String(trimmed.prefix(PraiseEntry.maxContentLength)),
            category: category,
            source: source,
            transcript: transcript
        )
        do {
            try repository.insert(entry)
            reload()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// '빠른 뿌듯 칩'을 눌렀을 때. 칩의 문구와 카테고리 그대로 오늘의 기록으로 저장한다.
    @discardableResult
    func add(_ chip: QuickPraiseChip) -> Bool {
        add(content: chip.title, category: chip.category, source: .quick)
    }

    func delete(_ entry: PraiseEntry) {
        do {
            try repository.delete(id: entry.id)
            reload()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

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
