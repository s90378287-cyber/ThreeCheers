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

    private let repository: any PraiseRepository
    let calendar: Calendar

    init(repository: any PraiseRepository, calendar: Calendar = .praise) {
        self.repository = repository
        self.calendar = calendar
        reload()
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

    // MARK: - 쓰기

    func reload() {
        do {
            entries = try repository.fetchAll().sorted { $0.createdAt > $1.createdAt }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// 새 칭찬을 저장한다. 성공하면 true.
    @discardableResult
    func add(content: String, category: PraiseCategory?, source: EntrySource = .text) -> Bool {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let entry = PraiseEntry(
            content: String(trimmed.prefix(PraiseEntry.maxContentLength)),
            category: category,
            source: source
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

    /// 오후 3:20
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute().locale(korean))
    }
}
