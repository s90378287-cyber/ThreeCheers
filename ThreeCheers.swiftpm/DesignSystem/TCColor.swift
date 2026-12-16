import SwiftUI

/// 뿌듯 색상 토큰.
/// 화면에서는 색상 값을 직접 쓰지 말고 항상 이 토큰을 사용한다.
/// 현재는 라이트 모드 전용이며, 다크 모드는 이 파일만 수정해 대응한다.
enum TCColor {
    // 배경
    static let background = Color(hex: 0xFBF6EE)      // 따뜻한 크림
    static let surface = Color(hex: 0xFFFDF9)         // 카드 표면
    static let surfaceMuted = Color(hex: 0xF4EDE2)    // 비활성 영역

    // 포인트 컬러
    static let lavender = Color(hex: 0xB8A9E0)
    static let lavenderSoft = Color(hex: 0xEDE8F8)
    static let lavenderDeep = Color(hex: 0x7E6BC4)    // 텍스트·아이콘용 진한 라벤더
    static let peach = Color(hex: 0xF6C1A6)
    static let peachSoft = Color(hex: 0xFDEDE4)
    static let peachDeep = Color(hex: 0xD9805C)

    // 텍스트
    static let ink = Color(hex: 0x3D3A4B)
    static let inkSecondary = Color(hex: 0x8A8597)
    static let inkDisabled = Color(hex: 0xBDB7C6)

    // 선·그림자
    static let divider = Color(hex: 0xEFE7DA)
    static let shadow = Color(hex: 0x3D3A4B).opacity(0.06)

    // 그래프
    /// 막대 그래프 기본 막대
    static let chartBar = lavender
    /// 가장 많은 막대 강조
    static let chartBarHighlight = lavenderDeep
    /// 그래프 눈금선
    static let chartGrid = Color(hex: 0xE9E1D3)

    /// 한 해 뿌듯 지도 칸 색 (0 = 기록 없음 → 4 = 많음)
    static let heatLevels: [Color] = [
        Color(hex: 0xF1E9DC),
        Color(hex: 0xDCD3F1),
        lavender,
        Color(hex: 0x9C8AD6),
        lavenderDeep,
    ]
    /// 아직 오지 않은 날
    static let heatFuture = Color(hex: 0xF7F1E7)

    /// 카테고리별 그래프 색
    static func category(_ category: PraiseCategory?) -> Color {
        switch category {
        case .effort: return Color(hex: 0x9C8AD6)    // 라벤더
        case .growth: return Color(hex: 0x8DBF9A)    // 세이지
        case .kindness: return Color(hex: 0xEFA3A8)  // 로즈
        case .courage: return Color(hex: 0xF0A77E)   // 살구
        case .rest: return Color(hex: 0x8FB6DD)      // 하늘
        case .selfCare: return Color(hex: 0xE8C468)  // 버터
        case nil: return inkDisabled                 // 미분류
        }
    }
}

extension Color {
    /// 0xRRGGBB 형식의 정수로 색상을 만든다.
    init(hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
