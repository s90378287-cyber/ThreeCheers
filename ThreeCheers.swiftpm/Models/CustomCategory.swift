import Foundation

/// 사용자가 직접 만든 카테고리 (1.2 '나만의 카테고리').
///
/// - 기본 6종(`PraiseCategory`)은 그대로 두고, 그 뒤에 이어 붙는다. 저장은 `CustomCategoryStore`.
/// - 기록에는 이 `id` 만 남긴다 (`PraiseEntry.customCategoryID`). 그래서 '삭제'는 목록에서 빼지 않고
///   숨긴다(`isHidden`) — 예전 기록의 이름·아이콘·색이 그대로 보여야 하기 때문이다.
/// - 이름은 사용자가 쓴 글이라 번역하지 않는다.
struct CustomCategory: Codable, Hashable, Identifiable {
    /// "c-" + UUID 소문자 8자리. 한 번 정하면 바꾸지 않는다.
    let id: String
    /// 공백 포함 8자 이하
    var title: String
    /// `CustomCategory.symbols` 중 하나 (SF Symbol)
    var symbol: String
    /// 0..<8 (`TCColor.categoryTint`)
    var tintIndex: Int
    var isHidden: Bool = false
    var createdAt: Date = .now

    init(id: String, title: String, symbol: String, tintIndex: Int, isHidden: Bool = false, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.tintIndex = tintIndex
        self.isHidden = isHidden
        self.createdAt = createdAt
    }

    /// 이름 최대 길이 (공백 포함)
    static let titleLimit = 8
    /// 한 번에 보이게 둘 수 있는 나만의 카테고리 수 (숨긴 것은 세지 않는다)
    static let maxVisibleCount = 12
    /// 색 개수 (`TCColor.categoryTint` 0..<8)
    static let tintCount = 8
    static let idPrefix = "c-"

    static func makeID() -> String {
        idPrefix + String(UUID().uuidString.lowercased().prefix(8))
    }

    /// 고를 수 있는 아이콘 24개 (SF Symbols, iOS 17). 순서대로 보여 준다.
    static let symbols: [String] = [
        "figure.run", "dumbbell", "figure.yoga", "bicycle", "figure.walk", "book",
        "pencil", "heart", "house", "fork.knife", "bed.double", "sun.max",
        "moon", "cup.and.saucer", "person.2", "bubble.left", "music.note", "paintbrush",
        "leaf", "star", "sparkles", "briefcase", "hand.thumbsup", "gift",
    ]

    /// 아이콘 읽기 이름 (VoiceOver). 빠른 칩과 같은 아이콘은 같은 이름을 쓴다.
    static func symbolName(_ symbol: String) -> String {
        switch symbol {
        case "figure.run": return String(localized: "symbol.run", defaultValue: "달리기", bundle: .l10n, locale: L10n.locale)
        case "figure.yoga": return String(localized: "symbol.yoga", defaultValue: "요가", bundle: .l10n, locale: L10n.locale)
        case "bicycle": return String(localized: "symbol.bicycle", defaultValue: "자전거", bundle: .l10n, locale: L10n.locale)
        case "person.2": return String(localized: "symbol.people", defaultValue: "사람들", bundle: .l10n, locale: L10n.locale)
        case "bubble.left": return String(localized: "symbol.talk", defaultValue: "대화", bundle: .l10n, locale: L10n.locale)
        case "sparkles": return String(localized: "symbol.sparkles", defaultValue: "반짝임", bundle: .l10n, locale: L10n.locale)
        case "briefcase": return String(localized: "symbol.work", defaultValue: "일", bundle: .l10n, locale: L10n.locale)
        case "hand.thumbsup": return String(localized: "symbol.thumbsup", defaultValue: "엄지 척", bundle: .l10n, locale: L10n.locale)
        case "gift": return String(localized: "symbol.gift", defaultValue: "선물", bundle: .l10n, locale: L10n.locale)
        default: return QuickChipStyle.symbolName(symbol)
        }
    }

    /// 색 읽기 이름 (VoiceOver). index 는 `TCColor.categoryTint` 자리.
    static func tintName(_ index: Int) -> String {
        switch index {
        case 0: return String(localized: "tint.lavender", defaultValue: "라벤더", bundle: .l10n, locale: L10n.locale)
        case 1: return String(localized: "tint.sage", defaultValue: "세이지", bundle: .l10n, locale: L10n.locale)
        case 2: return String(localized: "tint.rose", defaultValue: "로즈", bundle: .l10n, locale: L10n.locale)
        case 3: return String(localized: "tint.apricot", defaultValue: "살구", bundle: .l10n, locale: L10n.locale)
        case 4: return String(localized: "tint.sky", defaultValue: "하늘", bundle: .l10n, locale: L10n.locale)
        case 5: return String(localized: "tint.butter", defaultValue: "버터", bundle: .l10n, locale: L10n.locale)
        case 6: return String(localized: "tint.mint", defaultValue: "민트", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "tint.orchid", defaultValue: "오키드", bundle: .l10n, locale: L10n.locale)
        }
    }

    // 예전 저장본에 없는 값이 있어도 읽을 수 있게 직접 푼다.
    private enum CodingKeys: String, CodingKey {
        case id, title, symbol, tintIndex, isHidden, createdAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        symbol = try container.decodeIfPresent(String.self, forKey: .symbol) ?? "star"
        tintIndex = try container.decodeIfPresent(Int.self, forKey: .tintIndex) ?? 0
        isHidden = try container.decodeIfPresent(Bool.self, forKey: .isHidden) ?? false
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? .now
    }
}
