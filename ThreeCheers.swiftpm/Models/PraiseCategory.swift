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
        case .effort: return "노력"
        case .growth: return "성장"
        case .kindness: return "친절"
        case .courage: return "용기"
        case .rest: return "쉼"
        case .selfCare: return "나를 돌봄"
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
}
