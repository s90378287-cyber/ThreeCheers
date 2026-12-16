import SwiftUI

/// 칭찬노트 색상 토큰.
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
