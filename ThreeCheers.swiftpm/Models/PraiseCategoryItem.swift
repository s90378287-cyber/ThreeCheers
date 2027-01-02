import SwiftUI

/// 화면에 보여 줄 카테고리 하나 (기본 6종 · 나만의 카테고리 · 미분류를 한 가지로 다룬다).
///
/// 기록에는 `PraiseEntry.category`(기본) 또는 `customCategoryID`(나만의) 중 하나만 있다.
/// 이 타입이 둘을 풀어 이름·아이콘·색을 정한다. 앱 전용 (위젯은 컴파일하지 않는다 — `CustomCategoryStore` 를 읽는다).
struct PraiseCategoryItem: Hashable, Identifiable {
    enum Kind: Hashable {
        case builtIn(PraiseCategory)
        case custom(String)
        /// 기록에 나만의 카테고리 id 가 있는데 목록에서 찾지 못했을 때
        case uncategorized
    }

    let kind: Kind
    let title: String
    let symbol: String
    /// 나만의 카테고리 색 자리 (`TCColor.categoryTint`). 기본·미분류는 nil.
    let tintIndex: Int?
    /// 숨긴 나만의 카테고리인지 (예전 기록에는 그대로 보인다)
    let isHidden: Bool

    /// 기본은 rawValue("effort"), 나만의 카테고리는 "c-xxxxxxxx", 미분류는 "uncategorized".
    /// 기록 작성 시트의 선택 값으로도 쓴다.
    var id: String {
        switch kind {
        case .builtIn(let category): return category.rawValue
        case .custom(let id): return id
        case .uncategorized: return Self.uncategorizedID
        }
    }

    static let uncategorizedID = "uncategorized"

    var builtInCategory: PraiseCategory? {
        if case .builtIn(let category) = kind { return category }
        return nil
    }

    var customCategoryID: String? {
        if case .custom(let id) = kind { return id }
        return nil
    }

    var isCustom: Bool { customCategoryID != nil }

    /// 그래프·점 색. 기본은 지금과 같은 `TCColor.category`, 나만의 카테고리는 `categoryTint`, 미분류는 흐린 회색.
    var color: Color {
        switch kind {
        case .builtIn(let category): return TCColor.category(category)
        case .custom: return TCColor.categoryTint(tintIndex ?? 0)
        case .uncategorized: return TCColor.category(nil)
        }
    }

    // MARK: - 만들기

    static func builtIn(_ category: PraiseCategory) -> PraiseCategoryItem {
        PraiseCategoryItem(kind: .builtIn(category), title: category.label, symbol: category.systemImage,
                           tintIndex: nil, isHidden: false)
    }

    static func custom(_ category: CustomCategory) -> PraiseCategoryItem {
        PraiseCategoryItem(kind: .custom(category.id), title: category.title, symbol: category.symbol,
                           tintIndex: category.tintIndex, isHidden: category.isHidden)
    }

    static var uncategorized: PraiseCategoryItem {
        PraiseCategoryItem(kind: .uncategorized,
                           title: String(localized: "미분류", bundle: .l10n, locale: L10n.locale),
                           symbol: "questionmark.circle", tintIndex: nil, isHidden: false)
    }

    /// 기록의 카테고리를 푼다. 둘 다 없으면 nil (카테고리 칩을 그리지 않는다 — 지금과 같음).
    /// 나만의 카테고리 id 가 목록에 없으면 '미분류'.
    static func resolve(category: PraiseCategory?, customCategoryID: String?,
                        store: CustomCategoryStore = .shared) -> PraiseCategoryItem? {
        if let category { return .builtIn(category) }
        guard let customCategoryID else { return nil }
        return store.category(id: customCategoryID).map(PraiseCategoryItem.custom) ?? .uncategorized
    }

    /// 선택 값(`id`)에서 다시 찾는다 (기본 rawValue 또는 나만의 카테고리 id)
    static func resolve(selectionID: String?, store: CustomCategoryStore = .shared) -> PraiseCategoryItem? {
        guard let selectionID else { return nil }
        if let category = PraiseCategory(rawValue: selectionID) { return .builtIn(category) }
        return store.category(id: selectionID).map(PraiseCategoryItem.custom)
    }

    /// 선택 값 → 저장할 두 값 (둘 중 하나만)
    static func split(selectionID: String?) -> (category: PraiseCategory?, customCategoryID: String?) {
        guard let selectionID else { return (nil, nil) }
        if let category = PraiseCategory(rawValue: selectionID) { return (category, nil) }
        return (nil, selectionID)
    }

    /// 기록 작성에서 고를 수 있는 목록: 기본 6종 → 보이는 나만의 카테고리 (만든 순서)
    static func pickerItems(store: CustomCategoryStore = .shared) -> [PraiseCategoryItem] {
        PraiseCategory.allCases.map(PraiseCategoryItem.builtIn) + store.visibleCategories.map(PraiseCategoryItem.custom)
    }
}

extension PraiseEntry {
    /// 화면에 보여 줄 카테고리 (없으면 nil)
    var categoryItem: PraiseCategoryItem? {
        PraiseCategoryItem.resolve(category: category, customCategoryID: customCategoryID)
    }

    /// 기록 작성 시트의 선택 값
    var categorySelectionID: String? {
        category?.rawValue ?? customCategoryID
    }
}

extension PraiseStatistics.CategoryCount {
    /// 결산 도넛·막대 색
    var color: Color {
        if let category { return TCColor.category(category) }
        if let tintIndex { return TCColor.categoryTint(tintIndex) }
        return TCColor.category(nil)
    }
}
