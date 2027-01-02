import Foundation

/// 칭찬 기록 한 건.
///
/// 지금은 순수 값 타입(struct)이다. SwiftData를 붙일 때는 이 구조체를 그대로 두고
/// `@Model final class PraiseRecord` 를 따로 만들어 서로 변환한다.
/// (View와 Store는 계속 `PraiseEntry` 만 다루므로 화면 코드를 고칠 필요가 없다.)
///
/// CloudKit 동기화 제약을 미리 지키기 위해:
/// - 모든 필드는 기본값이 있거나 옵셔널이다.
/// - unique 제약을 쓰지 않는다. (id 중복 방지는 저장소에서 처리)
struct PraiseEntry: Identifiable, Hashable, Codable {
    let id: UUID
    var content: String
    var category: PraiseCategory?
    /// 나만의 카테고리 id ("c-xxxxxxxx", `CustomCategoryStore`). `category` 와 둘 중 하나만 값이 있다 — 둘 다 nil 이면 미분류.
    /// (1.2 에서 추가한 옵셔널 값이라 예전 기록은 nil. 이 파일은 위젯도 컴파일하므로 앱 전용 타입을 쓰지 않는다.)
    var customCategoryID: String?
    var source: EntrySource
    /// 음성 기록일 때 앱 문서 폴더 안의 오디오 파일 이름 (음성 기록 구현 후 사용)
    var audioFileName: String?
    /// 음성 인식으로 얻은 원문 (음성 기록 구현 후 사용)
    var transcript: String?
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        content: String,
        category: PraiseCategory? = nil,
        customCategoryID: String? = nil,
        source: EntrySource = .text,
        audioFileName: String? = nil,
        transcript: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date? = nil
    ) {
        self.id = id
        self.content = content
        // 둘 중 하나만: 기본 카테고리를 골랐으면 나만의 카테고리는 비운다
        self.category = category
        self.customCategoryID = category == nil ? customCategoryID : nil
        self.source = source
        self.audioFileName = audioFileName
        self.transcript = transcript
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
    }

    /// 본문 최대 길이
    static let maxContentLength = 500

    /// 빠른 기록이 기본 칩 처음 문구 그대로일 때의 기본 칩 id (한국어로 남겼든 영어로 남겼든 같은 id).
    /// 글·음성으로 직접 쓴 기록은 같은 문구여도 nil — 사용자가 쓴 글은 번역하지 않는다.
    var builtInChipID: String? {
        guard source == .quick else { return nil }
        return QuickPraiseChip.builtInID(matchingTitle: content)
    }

    /// 화면에 보여 줄 내용. 기본 칩으로 남긴 빠른 기록은 지금 앱 언어 문구로, 그 밖에는 저장된 원문 그대로.
    /// (저장된 `content` 는 바꾸지 않는다. 수정 시트는 원문을 보여 준다.)
    var displayContent: String {
        guard let id = builtInChipID, let title = QuickPraiseChip.currentBuiltInTitle(id: id) else { return content }
        return title
    }
}

/// 기록 방식
enum EntrySource: String, Codable, CaseIterable {
    case text
    case voice
    /// '빠른 뿌듯 칩'을 눌러 남긴 기록 (rawValue 는 저장 값이라 바꾸지 않는다)
    case quick

    var label: String {
        switch self {
        case .text: return String(localized: "텍스트", bundle: .l10n, locale: L10n.locale)
        case .voice: return String(localized: "음성", bundle: .l10n, locale: L10n.locale)
        case .quick: return String(localized: "빠른 기록", bundle: .l10n, locale: L10n.locale)
        }
    }

    var systemImage: String {
        switch self {
        case .text: return "pencil"
        case .voice: return "mic"
        case .quick: return "bolt.fill"
        }
    }
}
