import Foundation

/// 홈·기록하기 탭과 '빠른 뿌듯' 위젯의 '빠른 뿌듯 칩'.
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
    /// 숨긴 칩 (홈·기록하기·위젯 선택지에 안 보인다. 설정 > 빠른 뿌듯 칩 관리에서 다시 보이게 할 수 있다)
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
    var isBuiltIn: Bool { Self.builtIns.contains { $0.id == id } }

    /// 칩 문구 최대 글자 수 (공백 포함)
    static let titleLimit = 15

    /// 기본 칩 8개. 화면에 보여 주는 처음 순서 (자주 쓰는 순서).
    static let builtIns: [QuickPraiseChip] = [
        QuickPraiseChip(id: "water", title: "물 한 잔 마심", category: .selfCare),
        QuickPraiseChip(id: "task", title: "할 일 1개 끝냄", category: .effort),
        QuickPraiseChip(id: "walk", title: "운동·산책함", category: .effort),
        QuickPraiseChip(id: "rest", title: "제때 쉼", category: .rest),
        QuickPraiseChip(id: "wake", title: "일찍 일어남", category: .selfCare),
        QuickPraiseChip(id: "held", title: "감정 참고 넘김", category: .courage),
        QuickPraiseChip(id: "kind", title: "친절했음", category: .kindness),
        QuickPraiseChip(id: "learn", title: "새로 배움", category: .growth),
    ]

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
        case "star": return "별"
        case "heart": return "하트"
        case "leaf": return "잎"
        case "drop": return "물방울"
        case "sun.max": return "해"
        case "moon": return "달"
        case "book": return "책"
        case "pencil": return "연필"
        case "figure.walk": return "걷기"
        case "dumbbell": return "운동"
        case "fork.knife": return "식사"
        case "cup.and.saucer": return "차"
        case "bed.double": return "잠"
        case "music.note": return "음악"
        case "paintbrush": return "그림"
        case "house": return "집"
        case "phone": return "연락"
        case "checkmark.circle": return "완료"
        default: return "아이콘"
        }
    }
}
