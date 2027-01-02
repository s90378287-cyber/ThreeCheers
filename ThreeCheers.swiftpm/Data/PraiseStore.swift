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
    /// 카테고리는 기본(`category`)과 나만의 카테고리(`customCategoryID`) 중 하나만 남는다 (둘 다 주면 기본 카테고리).
    @discardableResult
    func add(content: String, category: PraiseCategory?, customCategoryID: String? = nil,
             source: EntrySource = .text, transcript: String? = nil) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let entry = PraiseEntry(
            content: String(trimmed.prefix(PraiseEntry.maxContentLength)),
            category: category,
            customCategoryID: customCategoryID,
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

    /// 홈 화면 위젯의 빠른 칩으로 남긴 뿌듯(App Group 우편함)을 실제 기록으로 옮긴다.
    /// 위젯에서 누른 시각 그대로 저장하고, 옮긴 개수를 돌려준다. 우편함이 비었으면 0.
    @discardableResult
    func importWidgetQuickPraises(from inboxURL: URL? = WidgetQuickPraiseInbox.sharedFileURL) -> Int {
        let pending = WidgetQuickPraiseInbox.drain(fileURL: inboxURL)
        guard !pending.isEmpty else { return 0 }
        var imported = 0
        for item in pending {
            // 누른 순간의 문구를 먼저 쓰고, 예전 우편함(문구 없음)은 칩 목록에서 찾는다
            let known = QuickChipStore.shared.chip(id: item.chipID) ?? QuickPraiseChip.builtIn(id: item.chipID)
            guard let title = item.title ?? known?.title else { continue }
            let category = item.categoryRaw.flatMap(PraiseCategory.init(rawValue:)) ?? (item.title == nil ? known?.category : nil)
            let entry = PraiseEntry(id: item.id, content: title, category: category,
                                    source: .quick, createdAt: item.createdAt)
            do {
                try repository.insert(entry)
                imported += 1
            } catch {
                errorMessage = error.localizedDescription
            }
        }
        reload()
        return imported
    }

    /// 이미 남긴 칭찬의 내용·카테고리를 고친다. 성공하면 true.
    /// 글·음성·빠른 기록 모두 같은 방식으로 고치고, 기록 방식(`source`)·남긴 시각(`createdAt`)·
    /// 음성 원문(`transcript`)·오디오 파일은 그대로 둔다. 바뀐 시각은 `updatedAt` 에만 남긴다.
    @discardableResult
    func update(_ entry: PraiseEntry, content: String, category: PraiseCategory?, customCategoryID: String? = nil) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        // 화면이 들고 있던 값이 오래됐을 수 있으니 저장소에서 읽은 최신 기록을 기준으로 고친다.
        var edited = entries.first(where: { $0.id == entry.id }) ?? entry
        edited.content = String(trimmed.prefix(PraiseEntry.maxContentLength))
        edited.category = category
        edited.customCategoryID = category == nil ? customCategoryID : nil
        edited.updatedAt = .now
        do {
            try repository.update(edited)
            reload()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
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
