import Foundation
import Observation

/// 빠른 뿌듯 칩 목록 (기본 8개 + 직접 만든 칩) 저장소.
///
/// - App Group `UserDefaults`(`group.com.ppudut.app`)에 JSON 으로 영구 저장한다. 앱을 다시 켜도 그대로이고,
///   홈 화면 위젯('위젯 편집'의 빠른 칩 고르기 · 빠른 뿌듯 위젯)도 같은 목록을 읽는다.
///   App Group 을 쓸 수 없는 빌드(Swift Playgrounds 등)에서는 앱 기본 `UserDefaults` 에 저장한다.
/// - 기본 칩은 지우지 않고 숨긴다. 직접 만든 칩은 지운다. 보이는 칩은 늘 1개 이상 남긴다.
/// - 문구는 앞뒤 공백을 지우고 공백 포함 15자까지, 다른 칩과 같은 문구(띄어쓰기·대소문자 무시)는 만들 수 없다.
/// - 이 파일은 위젯 확장도 함께 컴파일한다 (앱 전용 타입을 쓰지 않는다).
@Observable
final class QuickChipStore {
    static let shared = QuickChipStore()

    /// 저장 키
    static let storageKey = "ppudut.quickChips.v1"

    /// 위젯과 함께 쓰는 저장소. App Group 이 없으면 앱 기본 저장소.
    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: WidgetSnapshot.appGroupID) ?? .standard
    }

    /// 전체 칩 (숨긴 칩 포함). 화면에 보이는 순서.
    private(set) var chips: [QuickPraiseChip]

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = QuickChipStore.sharedDefaults) {
        self.defaults = defaults
        chips = Self.read(from: defaults)
    }

    // MARK: - 읽기

    /// 홈·위젯에 보이는 칩
    var visibleChips: [QuickPraiseChip] { chips.filter { !$0.isHidden } }
    /// 숨긴 칩
    var hiddenChips: [QuickPraiseChip] { chips.filter(\.isHidden) }
    /// 직접 만든 칩
    var customChips: [QuickPraiseChip] { chips.filter { !$0.isBuiltIn } }

    func chip(id: String) -> QuickPraiseChip? {
        chips.first { $0.id == id }
    }

    /// 다른 곳(위젯 확장 ↔ 앱)에서 바뀌었을 수 있으니 저장된 값을 다시 읽는다.
    func reload() {
        let fresh = Self.read(from: defaults)
        if fresh != chips { chips = fresh }
    }

    // MARK: - 문구 검사

    enum TitleProblem: Error, Equatable {
        case empty
        case tooLong
        case duplicate(String)

        /// 화면에 보여 주는 안내
        var message: String {
            switch self {
            case .empty: return String(localized: "칩 문구를 적어 주세요.", bundle: .l10n, locale: L10n.locale)
            case .tooLong: return String(localized: "칩 문구는 공백 포함 \(QuickPraiseChip.titleLimit)자까지 쓸 수 있어요.", bundle: .l10n, locale: L10n.locale)
            case .duplicate(let title): return String(localized: "'\(title)' 칩이 이미 있어요.", bundle: .l10n, locale: L10n.locale)
            }
        }
    }

    /// 앞뒤 공백을 지우고, 안의 연속 공백은 하나로
    static func normalizedTitle(_ raw: String) -> String {
        raw.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// 중복 비교용 (공백 없이 소문자)
    private static func comparisonKey(_ title: String) -> String {
        title.filter { !$0.isWhitespace }.lowercased()
    }

    /// 문구를 검사한다. 문제가 없으면 nil. `excluding` 은 수정 중인 칩 id (자기 자신과는 비교하지 않음)
    func problem(with rawTitle: String, excluding id: String? = nil) -> TitleProblem? {
        let title = Self.normalizedTitle(rawTitle)
        if title.isEmpty { return .empty }
        if title.count > QuickPraiseChip.titleLimit { return .tooLong }
        let key = Self.comparisonKey(title)
        if let same = chips.first(where: { $0.id != id && Self.comparisonKey($0.title) == key }) {
            return .duplicate(same.title)
        }
        return nil
    }

    // MARK: - 바꾸기

    /// 새 칩을 만들어 맨 끝에 붙인다.
    @discardableResult
    func add(title rawTitle: String, symbol: String? = nil, tintRaw: String? = nil) -> Result<QuickPraiseChip, TitleProblem> {
        if let problem = problem(with: rawTitle) { return .failure(problem) }
        let chip = QuickPraiseChip(id: "custom-" + String(UUID().uuidString.lowercased().prefix(8)),
                                   title: Self.normalizedTitle(rawTitle), category: nil,
                                   symbol: symbol, tintRaw: tintRaw)
        chips.append(chip)
        save()
        return .success(chip)
    }

    /// 문구·아이콘·색을 바꾼다 (기본 칩도 문구를 바꿀 수 있다. '기본 칩 복원'으로 되돌린다)
    @discardableResult
    func update(id: String, title rawTitle: String, symbol: String?, tintRaw: String?) -> Result<QuickPraiseChip, TitleProblem> {
        guard let index = chips.firstIndex(where: { $0.id == id }) else { return .failure(.empty) }
        if let problem = problem(with: rawTitle, excluding: id) { return .failure(problem) }
        chips[index].title = Self.normalizedTitle(rawTitle)
        chips[index].symbol = symbol
        chips[index].tintRaw = tintRaw
        save()
        return .success(chips[index])
    }

    /// 이 칩을 숨기거나 지우면 보이는 칩이 하나도 안 남는지
    func isLastVisible(_ id: String) -> Bool {
        let visible = visibleChips
        return visible.count <= 1 && visible.contains { $0.id == id }
    }

    /// 숨기기 / 다시 보이기. 마지막 남은 보이는 칩은 숨기지 않는다.
    @discardableResult
    func setHidden(_ hidden: Bool, id: String) -> Bool {
        guard let index = chips.firstIndex(where: { $0.id == id }) else { return false }
        if hidden && isLastVisible(id) { return false }
        chips[index].isHidden = hidden
        save()
        return true
    }

    /// 지우기. 직접 만든 칩은 목록에서 빼고, 기본 칩은 숨긴다. 마지막 남은 보이는 칩은 지우지 않는다.
    @discardableResult
    func delete(id: String) -> Bool {
        guard let index = chips.firstIndex(where: { $0.id == id }) else { return false }
        if isLastVisible(id) { return false }
        if chips[index].isBuiltIn {
            chips[index].isHidden = true
        } else {
            chips.remove(at: index)
        }
        save()
        return true
    }

    /// 순서 바꾸기 (설정 > 빠른 뿌듯 칩 관리)
    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        var moved = chips
        let items = source.sorted().map { moved[$0] }
        for index in source.sorted(by: >) { moved.remove(at: index) }
        let before = source.filter { $0 < destination }.count
        moved.insert(contentsOf: items, at: max(0, min(moved.count, destination - before)))
        chips = moved
        save()
    }

    /// 기본 칩 복원: 기본 칩 8개를 처음 문구·아이콘으로 되돌려 모두 보이게 하고 맨 앞에 처음 순서대로 둔다.
    /// 직접 만든 칩은 그대로 (뒤에) 둔다. 직접 만든 칩 문구가 기본 칩과 같으면 그 칩은 숨긴다.
    func restoreDefaults() {
        let builtIns = QuickPraiseChip.builtIns
        let builtInKeys = Set(builtIns.map { Self.comparisonKey($0.title) })
        let customs = chips.filter { !$0.isBuiltIn }.map { chip -> QuickPraiseChip in
            var chip = chip
            if builtInKeys.contains(Self.comparisonKey(chip.title)) { chip.isHidden = true }
            return chip
        }
        chips = builtIns + customs
        save()
    }

    // MARK: - 저장

    private func save() {
        guard let data = try? JSONEncoder().encode(chips) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func read(from defaults: UserDefaults) -> [QuickPraiseChip] {
        guard let data = defaults.data(forKey: storageKey),
              let stored = try? JSONDecoder().decode([QuickPraiseChip].self, from: data),
              !stored.isEmpty
        else { return QuickPraiseChip.builtIns }
        // 기본 칩 문구를 고치지 않았다면 지금 앱 언어의 문구로 보여 준다 (언어를 바꿔도 따라 바뀐다)
        let defaultTitles = Dictionary(uniqueKeysWithValues: QuickPraiseChip.builtIns.map { ($0.id, $0.title) })
        let current = stored.map { chip -> QuickPraiseChip in
            guard QuickPraiseChip.hasDefaultTitle(chip), let title = defaultTitles[chip.id] else { return chip }
            var chip = chip
            chip.title = title
            return chip
        }
        // 앱이 업데이트되며 새 기본 칩이 생겼다면 뒤에 붙인다
        let known = Set(current.map(\.id))
        let missing = QuickPraiseChip.builtIns.filter { !known.contains($0.id) }
        var result = current + missing
        if !result.contains(where: { !$0.isHidden }), !result.isEmpty {
            result[0].isHidden = false
        }
        return result
    }
}
