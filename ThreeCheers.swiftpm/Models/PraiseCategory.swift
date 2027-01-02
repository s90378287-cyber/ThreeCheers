import Foundation

/// 칭찬 카테고리. 선택 사항이며 결산 화면의 분포 계산에 쓰인다.
/// rawValue 는 저장 값이므로 한 번 정하면 바꾸지 않는다.
enum PraiseCategory: String, Codable, CaseIterable, Identifiable {
    case effort
    case growth
    case kindness
    case courage
    case rest
    case selfCare

    var id: String { rawValue }

    var label: String {
        switch self {
        case .effort: return String(localized: "노력", bundle: .l10n, locale: L10n.locale)
        case .growth: return String(localized: "성장", bundle: .l10n, locale: L10n.locale)
        case .kindness: return String(localized: "친절", bundle: .l10n, locale: L10n.locale)
        case .courage: return String(localized: "용기", bundle: .l10n, locale: L10n.locale)
        case .rest: return String(localized: "쉼", bundle: .l10n, locale: L10n.locale)
        case .selfCare: return String(localized: "나를 돌봄", bundle: .l10n, locale: L10n.locale)
        }
    }

    var systemImage: String {
        switch self {
        case .effort: return "figure.run"
        case .growth: return "leaf"
        case .kindness: return "heart"
        case .courage: return "flame"
        case .rest: return "cup.and.saucer"
        case .selfCare: return "sparkles"
        }
    }

    /// 카테고리 색 팔레트(`TCColor.categoryTint`)에서 이 카테고리가 쓰는 자리. 색 자체는 `TCColor.category(_:)` 와 같다.
    var tintIndex: Int {
        switch self {
        case .effort: return 0
        case .growth: return 1
        case .kindness: return 2
        case .courage: return 3
        case .rest: return 4
        case .selfCare: return 5
        }
    }
}
