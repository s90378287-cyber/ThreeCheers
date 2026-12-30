import Foundation

/// 위젯의 빠른 칩으로 남긴 뿌듯 하나 (앱이 아직 저장소에 옮기지 않은 것).
struct PendingQuickPraise: Codable, Equatable, Identifiable {
    var id: UUID
    /// `QuickPraiseChip.id`
    var chipID: String
    /// 위젯에서 누른 시각 (앱이 이 시각 그대로 기록을 만든다)
    var createdAt: Date
    /// 누른 순간의 칩 문구·카테고리 (앱이 옮기기 전에 칩을 지우거나 고쳐도 누른 그대로 남긴다)
    var title: String?
    var categoryRaw: String?

    init(id: UUID, chipID: String, createdAt: Date, title: String? = nil, categoryRaw: String? = nil) {
        self.id = id
        self.chipID = chipID
        self.createdAt = createdAt
        self.title = title
        self.categoryRaw = categoryRaw
    }
}

/// 위젯 → 앱 빠른 뿌듯 우편함.
///
/// 위젯 확장은 앱의 저장소(SwiftData)를 열지 않는다. 대신 빠른 칩을 누르면 App Group 폴더의
/// 작은 JSON 파일에 '누른 칩·시각'을 적고, 위젯 요약(`WidgetSnapshot`)의 숫자를 바로 올린다.
/// 앱은 열리거나 앞으로 나올 때 이 우편함을 비우며 실제 기록으로 저장한다 (`PraiseStore.importWidgetQuickPraises`).
/// 앱과 위젯이 동시에 파일을 고치지 않도록 NSFileCoordinator 로 읽고 쓴다.
enum WidgetQuickPraiseInbox {
    static let fileName = "widget-quick-inbox.json"

    /// App Group 폴더 안의 우편함 파일. App Group 을 쓸 수 없는 빌드면 nil.
    static var sharedFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID)?
            .appendingPathComponent(fileName)
    }

    /// 칩 하나를 우편함에 넣는다. 파일을 쓸 수 없으면 false.
    @discardableResult
    static func append(_ item: PendingQuickPraise, fileURL: URL? = sharedFileURL) -> Bool {
        guard let url = fileURL else { return false }
        var success = false
        coordinate(url) { target in
            var items = read(target)
            items.append(item)
            success = write(items, to: target)
        }
        return success
    }

    /// 우편함을 읽고 비운다 (앱 쪽). 읽은 것은 누른 순서대로 돌려준다.
    static func drain(fileURL: URL? = sharedFileURL) -> [PendingQuickPraise] {
        guard let url = fileURL else { return [] }
        var items: [PendingQuickPraise] = []
        coordinate(url) { target in
            items = read(target)
            if !items.isEmpty { try? FileManager.default.removeItem(at: target) }
        }
        return items.sorted { $0.createdAt < $1.createdAt }
    }

    /// 비우지 않고 들여다본다
    static func peek(fileURL: URL? = sharedFileURL) -> [PendingQuickPraise] {
        guard let url = fileURL else { return [] }
        var items: [PendingQuickPraise] = []
        coordinate(url) { items = read($0) }
        return items
    }

    /// 위젯의 빠른 칩을 눌렀을 때 하는 일 전부: 우편함에 넣고, 위젯 요약 숫자·문장을 바로 올린다.
    /// - Returns: 우편함에 넣었으면 true (App Group 이 없는 빌드면 false)
    @discardableResult
    static func record(chipID: String, now: Date = .now, calendar: Calendar = .praise,
                       chips: QuickChipStore = .shared,
                       inboxURL: URL? = sharedFileURL, snapshotURL: URL? = WidgetSnapshot.sharedFileURL) -> Bool {
        chips.reload()   // 앱에서 칩을 고쳤을 수 있으니 저장된 목록을 다시 읽는다
        guard let chip = chips.chip(id: chipID) ?? QuickPraiseChip.builtIn(id: chipID) else { return false }
        let item = PendingQuickPraise(id: UUID(), chipID: chip.id, createdAt: now,
                                      title: chip.title, categoryRaw: chip.category?.rawValue)
        guard append(item, fileURL: inboxURL) else { return false }
        let base = WidgetSnapshot.load(from: snapshotURL) ?? .empty(now: now, calendar: calendar)
        _ = try? base.recording(content: chip.title, chipID: QuickPraiseChip.hasDefaultTitle(chip) ? chip.id : nil, at: now, calendar: calendar).save(to: snapshotURL)
        return true
    }

    // MARK: - 파일

    private static func coordinate(_ url: URL, _ body: (URL) -> Void) {
        let coordinator = NSFileCoordinator()
        var error: NSError?
        coordinator.coordinate(writingItemAt: url, options: .forMerging, error: &error) { target in
            body(target)
        }
    }

    private static func read(_ url: URL) -> [PendingQuickPraise] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return (try? decoder.decode([PendingQuickPraise].self, from: data)) ?? []
    }

    private static func write(_ items: [PendingQuickPraise], to url: URL) -> Bool {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        guard let data = try? encoder.encode(items) else { return false }
        return (try? data.write(to: url, options: .atomic)) != nil
    }
}
