import Foundation
import Observation

/// 나만의 카테고리 목록 저장소 (`QuickChipStore` 와 같은 방식).
///
/// - App Group `UserDefaults` 에 JSON 배열로 영구 저장한다 (App Group 이 없으면 앱 기본 `UserDefaults`).
/// - 기본 6종(`PraiseCategory`)은 여기 없다. 바꾸거나 숨길 수 없다.
/// - '삭제'는 없다: 숨기면(`isHidden`) 새 기록 고르기에서만 안 보이고, 예전 기록·결산에는 이름·아이콘·색이 그대로 나온다.
///   설정 > 나만의 카테고리의 '숨긴 카테고리'에서 다시 보이게 할 수 있다.
/// - 이름은 앞뒤 공백을 지우고 공백 포함 8자까지. 기본 6종 이름이나 다른 나만의 카테고리(숨긴 것 포함)와 같은 이름은
///   만들 수 없다 (띄어쓰기·대소문자 무시). 보이는 나만의 카테고리는 최대 12개.
@Observable
final class CustomCategoryStore {
    static let shared = CustomCategoryStore()

    /// 저장 키
    static let storageKey = "ppudut.customCategories.v1"

    /// 전체 (숨긴 것 포함). 만든 순서.
    private(set) var categories: [CustomCategory]

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = QuickChipStore.sharedDefaults) {
        self.defaults = defaults
        categories = Self.read(from: defaults)
    }

    // MARK: - 읽기

    /// 새 기록에서 고를 수 있는 것
    var visibleCategories: [CustomCategory] { categories.filter { !$0.isHidden } }
    /// 숨긴 것 (예전 기록에는 그대로 보인다)
    var hiddenCategories: [CustomCategory] { categories.filter(\.isHidden) }

    func category(id: String) -> CustomCategory? {
        categories.first { $0.id == id }
    }

    func reload() {
        let fresh = Self.read(from: defaults)
        if fresh != categories { categories = fresh }
    }

    // MARK: - 검사

    enum CategoryProblem: Error, Equatable {
        case empty
        case tooLong
        /// 기본 카테고리나 보이는 나만의 카테고리와 같은 이름
        case duplicate(String)
        /// 숨긴 나만의 카테고리와 같은 이름 (다시 보이게 하면 된다)
        case duplicateHidden(String)
        case tooMany
        case invalidSymbol
        case invalidTint
        case notFound

        /// 화면에 보여 주는 안내
        var message: String {
            switch self {
            case .empty:
                return String(localized: "카테고리 이름을 적어 주세요.", bundle: .l10n, locale: L10n.locale)
            case .tooLong:
                return String(localized: "카테고리 이름은 공백 포함 \(CustomCategory.titleLimit)자까지 쓸 수 있어요.", bundle: .l10n, locale: L10n.locale)
            case .duplicate(let title):
                return String(localized: "'\(title)' 카테고리가 이미 있어요.", bundle: .l10n, locale: L10n.locale)
            case .duplicateHidden(let title):
                return String(localized: "'\(title)' 카테고리는 숨겨 두었어요. 설정 > 나만의 카테고리에서 다시 보이게 할 수 있어요.", bundle: .l10n, locale: L10n.locale)
            case .tooMany:
                return String(localized: "나만의 카테고리는 \(CustomCategory.maxVisibleCount)개까지 보이게 둘 수 있어요. 안 쓰는 카테고리를 숨겨 주세요.", bundle: .l10n, locale: L10n.locale)
            case .invalidSymbol:
                return String(localized: "목록에 있는 아이콘을 골라 주세요.", bundle: .l10n, locale: L10n.locale)
            case .invalidTint:
                return String(localized: "목록에 있는 색을 골라 주세요.", bundle: .l10n, locale: L10n.locale)
            case .notFound:
                return String(localized: "카테고리를 찾지 못했어요.", bundle: .l10n, locale: L10n.locale)
            }
        }
    }

    /// 앞뒤 공백을 지우고, 안의 연속 공백은 하나로
    static func normalizedTitle(_ raw: String) -> String {
        raw.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// 중복 비교용 (공백 없이 소문자)
    static func comparisonKey(_ title: String) -> String {
        title.filter { !$0.isWhitespace }.lowercased()
    }

    /// 이름을 검사한다. 문제가 없으면 nil. `excluding` 은 수정 중인 카테고리 id (자기 자신과는 비교하지 않음).
    /// 새로 만들 때(`excluding == nil`)는 보이는 개수가 이미 최대인지도 본다.
    func problem(with rawTitle: String, excluding id: String? = nil) -> CategoryProblem? {
        let title = Self.normalizedTitle(rawTitle)
        if title.isEmpty { return .empty }
        if title.count > CustomCategory.titleLimit { return .tooLong }
        let key = Self.comparisonKey(title)
        if let builtIn = PraiseCategory.allCases.first(where: { Self.comparisonKey($0.label) == key }) {
            return .duplicate(builtIn.label)
        }
        if let same = categories.first(where: { $0.id != id && Self.comparisonKey($0.title) == key }) {
            return same.isHidden ? .duplicateHidden(same.title) : .duplicate(same.title)
        }
        if id == nil, visibleCategories.count >= CustomCategory.maxVisibleCount { return .tooMany }
        return nil
    }

    /// 이름·아이콘·색을 모두 검사한다.
    func problem(title rawTitle: String, symbol: String, tint: Int, excluding id: String? = nil) -> CategoryProblem? {
        if let problem = problem(with: rawTitle, excluding: id) { return problem }
        if !CustomCategory.symbols.contains(symbol) { return .invalidSymbol }
        if !(0..<CustomCategory.tintCount).contains(tint) { return .invalidTint }
        return nil
    }

    // MARK: - 바꾸기

    /// 새 카테고리를 만들어 맨 끝에 붙인다.
    @discardableResult
    func add(title rawTitle: String, symbol: String, tint: Int, now: Date = .now) -> Result<CustomCategory, CategoryProblem> {
        if let problem = problem(title: rawTitle, symbol: symbol, tint: tint) { return .failure(problem) }
        var id = CustomCategory.makeID()
        while categories.contains(where: { $0.id == id }) { id = CustomCategory.makeID() }
        let category = CustomCategory(id: id, title: Self.normalizedTitle(rawTitle), symbol: symbol,
                                      tintIndex: tint, createdAt: now)
        categories.append(category)
        save()
        return .success(category)
    }

    /// 이름·아이콘·색을 바꾼다. 이 카테고리로 남긴 예전 기록도 새 이름으로 보인다 (기록에는 id 만 있으므로).
    @discardableResult
    func update(id: String, title rawTitle: String, symbol: String, tint: Int) -> Result<CustomCategory, CategoryProblem> {
        guard let index = categories.firstIndex(where: { $0.id == id }) else { return .failure(.notFound) }
        if let problem = problem(title: rawTitle, symbol: symbol, tint: tint, excluding: id) { return .failure(problem) }
        categories[index].title = Self.normalizedTitle(rawTitle)
        categories[index].symbol = symbol
        categories[index].tintIndex = tint
        save()
        return .success(categories[index])
    }

    /// 숨기기 / 다시 보이기. 보이는 개수가 이미 최대면 다시 보이게 하지 않는다 (`.tooMany`).
    @discardableResult
    func setHidden(_ hidden: Bool, id: String) -> CategoryProblem? {
        guard let index = categories.firstIndex(where: { $0.id == id }) else { return .notFound }
        if categories[index].isHidden == hidden { return nil }
        if !hidden, visibleCategories.count >= CustomCategory.maxVisibleCount { return .tooMany }
        categories[index].isHidden = hidden
        save()
        return nil
    }

    // MARK: - 저장

    private func save() {
        guard let data = try? JSONEncoder().encode(categories) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func read(from defaults: UserDefaults) -> [CustomCategory] {
        guard let data = defaults.data(forKey: storageKey),
              let stored = try? JSONDecoder().decode([CustomCategory].self, from: data)
        else { return [] }
        // 같은 id 가 두 번 있으면 앞의 것만 쓴다
        var seen = Set<String>()
        return stored.filter { seen.insert($0.id).inserted }
    }
}
