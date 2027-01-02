import SwiftUI

/// 뿌듯 색상 토큰.
/// 화면에서는 색상 값을 직접 쓰지 말고 항상 이 토큰을 사용한다.
/// 색은 `ThemeManager` 가 가진 지금 테마의 팔레트에서 나오므로,
/// 설정에서 테마를 바꾸면 이 토큰을 읽는 화면이 바로 다시 그려진다.
/// 현재는 라이트 모드 전용이며, 다크 모드는 이 파일만 수정해 대응한다.
enum TCColor {
    private static var palette: TCThemePalette { ThemeManager.shared.palette }

    // 배경
    static var background: Color { palette.background }      // 아주 밝은 종이빛 바탕
    static var surface: Color { palette.surface }            // 카드 표면
    static var surfaceMuted: Color { palette.surfaceMuted }  // 비활성 영역

    // 포인트 컬러 (선택한 테마)
    static var accent: Color { palette.accent }              // 텍스트·아이콘·주요 버튼
    static var accentSoft: Color { palette.accentSoft }      // 카드 채움
    static var accentMid: Color { palette.accentMid }        // 장식 아이콘·그래프 기본 막대
    static var accentBorder: Color { palette.accentBorder }  // 선택 테두리
    static var cardBorder: Color { palette.cardBorder }      // 바탕과 비슷한 카드의 테두리

    // 보조 포인트
    static var secondary: Color { palette.secondary }
    static var secondarySoft: Color { palette.secondarySoft }
    static var secondaryStrong: Color { palette.secondaryStrong }

    // 텍스트
    static let ink = Color(hex: 0x3D3A4B)
    static let inkSecondary = Color(hex: 0x8A8597)
    static let inkDisabled = Color(hex: 0xBDB7C6)

    // 선·그림자
    static var divider: Color { palette.divider }
    static let shadow = Color(hex: 0x3D3A4B).opacity(0.06)

    // 그래프
    /// 막대 그래프 기본 막대
    static var chartBar: Color { palette.accentMid }
    /// 가장 많은 막대 강조
    static var chartBarHighlight: Color { palette.accent }
    /// 그래프 눈금선
    static var chartGrid: Color { palette.chartGrid }

    /// 한 해 뿌듯 지도 칸 색 (0 = 기록 없음, 1개, 2개, 3개 이상)
    static var heatLevels: [Color] { palette.heatLevels }
    /// 아직 오지 않은 날
    static var heatFuture: Color { palette.heatFuture }

    /// 카테고리별 그래프 색 (테마와 무관하게 카테고리를 구분한다)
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

    /// 나만의 카테고리 색 8가지 (테마와 무관한 고정 팔레트, index 0..<8).
    /// 0~5 는 기본 카테고리 색과 같다 (effort 0 · growth 1 · kindness 2 · courage 3 · rest 4 · selfCare 5).
    /// 범위를 벗어난 값은 0..<8 로 돌려 쓴다.
    static func categoryTint(_ index: Int) -> Color {
        let hexes: [UInt32] = [0x9C8AD6, 0x8DBF9A, 0xEFA3A8, 0xF0A77E, 0x8FB6DD, 0xE8C468, 0x7FC4C9, 0xD89ACB]
        let safe = ((index % hexes.count) + hexes.count) % hexes.count
        return Color(hex: hexes[safe])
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
