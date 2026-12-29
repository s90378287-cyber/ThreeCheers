import Foundation

/// 캘린더 날짜 아래에 붙는 배지의 단계.
///
/// 그날 남긴 뿌듯 개수에 따라 배지가 커지고 진해진다.
/// 한 달을 채우는 재미가 느껴지도록, 3개 이상은 반짝이 배지로 보여 준다.
/// (화면과 분리된 순수 계산이라 `DebugSelfTest` 에서도 그대로 검사한다.)
enum DayBadgeLevel: Int, CaseIterable {
    /// 그날 기록 없음 — 배지를 그리지 않는다
    case none = 0
    /// 1개 — 작은 동그라미
    case one = 1
    /// 2개 — 조금 큰 동그라미
    case two = 2
    /// 3개 이상 — 반짝이 배지
    case many = 3

    init(count: Int) {
        switch count {
        case ..<1: self = .none
        case 1: self = .one
        case 2: self = .two
        default: self = .many
        }
    }

    var hasBadge: Bool { self != .none }

    /// 하루 기록이 여러 개일 때 화면 읽기용 설명
    var accessibilityDescription: String? {
        switch self {
        case .none: return nil
        case .one: return String(localized: "작은 동그라미", bundle: .l10n, locale: L10n.locale)
        case .two: return String(localized: "동그라미", bundle: .l10n, locale: L10n.locale)
        case .many: return String(localized: "반짝이", bundle: .l10n, locale: L10n.locale)
        }
    }
}
