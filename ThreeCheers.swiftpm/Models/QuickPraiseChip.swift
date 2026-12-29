import Foundation

/// 홈과 '빠른 뿌듯' 위젯의 '빠른 뿌듯 칩'.
///
/// 글을 쓰지 않아도 탭 한 번으로 오늘의 뿌듯을 남길 수 있게 하는 짧은 문장이다.
/// 칩을 누르면 칩의 `title` 이 그대로 기록 내용이 되고, `category` 가 있으면 함께 저장된다.
/// (같은 칩을 여러 번 누르면 그만큼 기록이 쌓이고, 결산의 '가장 많이 한 뿌듯' 순위에 반영된다.)
///
/// 기본 칩 8개(`builtIns`)에 더해 사용자가 직접 만든 칩도 같은 모양으로 저장된다 (`QuickChipStore`).
/// 저장되는 값은 `PraiseEntry.content` 이므로, 나중에 문구를 바꿔도 이미 남긴 기록의 내용은 바뀌지 않는다.
struct QuickPraiseChip: Identifiable, Hashable, Codable {
    /// 저장·테스트에 쓰는 고정 식별자. 기본 칩은 "water" 처럼 짧은 이름, 직접 만든 칩은 "custom-…"
    let id: String
    /// 기록 내용이 되는 짧은 문장 (공백 포함 최대 `titleLimit` 글자)
    var title: String
    /// 함께 저장하는 카테고리 (직접 만든 칩은 없음)
    var category: PraiseCategory?
    /// 직접 고른 작은 아이콘 (SF Symbol 이름, `QuickChipStyle.symbols` 중 하나). 없으면 카테고리 아이콘
    var symbol: String?
    /// 직접 고른 색 (테마 이름). 없으면 지금 테마 색
    var tintRaw: String?
    /// 숨긴 칩 (홈·위젯 선택지에 안 보인다. 설정 > 빠른 뿌듯 칩 관리에서 다시 보이게 할 수 있다)
    var isHidden: Bool = false

    init(id: String, title: String, category: PraiseCategory? = nil,
         symbol: String? = nil, tintRaw: String? = nil, isHidden: Bool = false) {
        self.id = id
        self.title = title
        self.category = category
        self.symbol = symbol
        self.tintRaw = tintRaw
        self.isHidden = isHidden
    }

    /// 칩 앞에 붙는 아이콘
    var systemImage: String {
        if let symbol { return symbol }
        return category?.systemImage ?? QuickChipStyle.defaultSymbol
    }

    /// 직접 고른 색의 테마 (없으면 nil → 지금 테마 색)
    var tintTheme: AppTheme? { tintRaw.flatMap(AppTheme.init(rawValue:)) }

    /// 앱이 처음부터 주는 칩인지
    var isBuiltIn: Bool { Self.builtInTitleKeys[id] != nil }

    /// 칩 문구 최대 글자 수 (공백 포함)
    static let titleLimit = 15

    /// 기본 칩 8개. 화면에 보여 주는 처음 순서 (자주 쓰는 순서). 문구는 지금 앱 언어로.
    static var builtIns: [QuickPraiseChip] {
        [
            QuickPraiseChip(id: "water", title: String(localized: "물 한 잔 마심", bundle: .l10n, locale: L10n.locale), category: .selfCare),
            QuickPraiseChip(id: "task", title: String(localized: "할 일 1개 끝냄", bundle: .l10n, locale: L10n.locale), category: .effort),
            QuickPraiseChip(id: "walk", title: String(localized: "운동·산책함", bundle: .l10n, locale: L10n.locale), category: .effort),
            QuickPraiseChip(id: "rest", title: String(localized: "제때 쉼", bundle: .l10n, locale: L10n.locale), category: .rest),
            QuickPraiseChip(id: "wake", title: String(localized: "일찍 일어남", bundle: .l10n, locale: L10n.locale), category: .selfCare),
            QuickPraiseChip(id: "held", title: String(localized: "감정 참고 넘김", bundle: .l10n, locale: L10n.locale), category: .courage),
            QuickPraiseChip(id: "kind", title: String(localized: "친절했음", bundle: .l10n, locale: L10n.locale), category: .kindness),
            QuickPraiseChip(id: "learn", title: String(localized: "새로 배움", bundle: .l10n, locale: L10n.locale), category: .growth),
        ]
    }

    /// 기본 칩의 처음 문구 (한국어 원문 = Localizable.xcstrings 키)
    static let builtInTitleKeys: [String: String] = [
        "water": "물 한 잔 마심", "task": "할 일 1개 끝냄", "walk": "운동·산책함", "rest": "제때 쉼",
        "wake": "일찍 일어남", "held": "감정 참고 넘김", "kind": "친절했음", "learn": "새로 배움",
    ]

    /// 저장된 기본 칩 문구가 (어느 언어로든) 처음 문구 그대로인지.
    /// 그대로면 앱 언어를 바꿀 때 문구도 따라 바뀌고, 사용자가 고친 문구는 그대로 둔다.
    static func hasDefaultTitle(_ chip: QuickPraiseChip) -> Bool {
        guard let key = builtInTitleKeys[chip.id] else { return false }
        return L10n.allTranslations(of: key).contains(chip.title)
    }

    /// 기본 칩 문구(지원하는 모든 언어) → 기본 칩 id. 앞뒤·연속 공백을 정리한 문구로 찾는다.
    private static let builtInIDsByTitle: [String: String] = {
        var result: [String: String] = [:]
        for (id, key) in builtInTitleKeys {
            for title in L10n.allTranslations(of: key) {
                result[normalized(title)] = id
            }
        }
        return result
    }()

    private static func normalized(_ text: String) -> String {
        text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// 기록 문구가 (어느 언어로든) 기본 칩 처음 문구 그대로면 그 칩 id
    static func builtInID(matchingTitle title: String) -> String? {
        builtInIDsByTitle[normalized(title)]
    }

    /// 기본 칩의 지금 앱 언어 문구 (처음 문구 기준. 사용자가 고친 칩 문구와는 상관없다)
    static func currentBuiltInTitle(id: String) -> String? {
        builtInTitleKeys[id].map { L10n.lookup($0) }
    }

    /// 기본 칩을 id 로 찾는다 (사용자가 바꾼 문구는 `QuickChipStore.chip(id:)` 로 찾는다)
    static func builtIn(id: String) -> QuickPraiseChip? {
        builtIns.first { $0.id == id }
    }

    // MARK: - 저장 (예전에 없던 값은 비어 있어도 읽는다)

    private enum CodingKeys: String, CodingKey {
        case id, title, category, symbol, tintRaw, isHidden
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        category = try container.decodeIfPresent(PraiseCategory.self, forKey: .category)
        symbol = try container.decodeIfPresent(String.self, forKey: .symbol)
        tintRaw = try container.decodeIfPresent(String.self, forKey: .tintRaw)
        isHidden = try container.decodeIfPresent(Bool.self, forKey: .isHidden) ?? false
    }
}

/// 직접 만드는 칩에서 고를 수 있는 작은 아이콘.
enum QuickChipStyle {
    static let defaultSymbol = "star"

    /// 아이콘 후보 (SF Symbols). 순서대로 보여 준다.
    static let symbols: [String] = [
        "star", "heart", "leaf", "drop", "sun.max", "moon",
        "book", "pencil", "figure.walk", "dumbbell", "fork.knife", "cup.and.saucer",
        "bed.double", "music.note", "paintbrush", "house", "phone", "checkmark.circle",
    ]

    /// 아이콘 읽기 이름 (VoiceOver)
    static func symbolName(_ symbol: String) -> String {
        switch symbol {
        case "star": return String(localized: "symbol.star", defaultValue: "별", bundle: .l10n, locale: L10n.locale)
        case "heart": return String(localized: "symbol.heart", defaultValue: "하트", bundle: .l10n, locale: L10n.locale)
        case "leaf": return String(localized: "symbol.leaf", defaultValue: "잎", bundle: .l10n, locale: L10n.locale)
        case "drop": return String(localized: "symbol.drop", defaultValue: "물방울", bundle: .l10n, locale: L10n.locale)
        case "sun.max": return String(localized: "symbol.sun", defaultValue: "해", bundle: .l10n, locale: L10n.locale)
        case "moon": return String(localized: "symbol.moon", defaultValue: "달", bundle: .l10n, locale: L10n.locale)
        case "book": return String(localized: "symbol.book", defaultValue: "책", bundle: .l10n, locale: L10n.locale)
        case "pencil": return String(localized: "symbol.pencil", defaultValue: "연필", bundle: .l10n, locale: L10n.locale)
        case "figure.walk": return String(localized: "symbol.walk", defaultValue: "걷기", bundle: .l10n, locale: L10n.locale)
        case "dumbbell": return String(localized: "symbol.dumbbell", defaultValue: "운동", bundle: .l10n, locale: L10n.locale)
        case "fork.knife": return String(localized: "symbol.meal", defaultValue: "식사", bundle: .l10n, locale: L10n.locale)
        case "cup.and.saucer": return String(localized: "symbol.tea", defaultValue: "차", bundle: .l10n, locale: L10n.locale)
        case "bed.double": return String(localized: "symbol.bed", defaultValue: "잠", bundle: .l10n, locale: L10n.locale)
        case "music.note": return String(localized: "symbol.music", defaultValue: "음악", bundle: .l10n, locale: L10n.locale)
        case "paintbrush": return String(localized: "symbol.paintbrush", defaultValue: "그림", bundle: .l10n, locale: L10n.locale)
        case "house": return String(localized: "symbol.house", defaultValue: "집", bundle: .l10n, locale: L10n.locale)
        case "phone": return String(localized: "symbol.phone", defaultValue: "연락", bundle: .l10n, locale: L10n.locale)
        case "checkmark.circle": return String(localized: "symbol.check", defaultValue: "완료", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "symbol.icon", defaultValue: "아이콘", bundle: .l10n, locale: L10n.locale)
        }
    }
}
