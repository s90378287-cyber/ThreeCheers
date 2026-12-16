import SwiftUI

/// 간격 토큰 (4pt 단위)
enum TCSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32

    /// 화면 좌우 여백
    static let screenHorizontal: CGFloat = 20
}

/// 모서리 둥글기 토큰
enum TCRadius {
    static let chip: CGFloat = 12
    static let button: CGFloat = 16
    static let card: CGFloat = 20
}
