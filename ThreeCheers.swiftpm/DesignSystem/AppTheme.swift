import SwiftUI

/// 사용자가 설정에서 고를 수 있는 파스텔 테마.
enum AppTheme: String, CaseIterable, Identifiable {
    case lilac
    case pink
    case blue
    case mint
    case lemon

    var id: String { rawValue }

    /// 설정 화면에 보여 주는 한국어 이름.
    var title: String {
        switch self {
        case .lilac: return String(localized: "라일락", bundle: .l10n, locale: L10n.locale)
        case .pink: return String(localized: "연핑크", bundle: .l10n, locale: L10n.locale)
        case .blue: return String(localized: "연블루", bundle: .l10n, locale: L10n.locale)
        case .mint: return String(localized: "연두", bundle: .l10n, locale: L10n.locale)
        case .lemon: return String(localized: "레몬", bundle: .l10n, locale: L10n.locale)
        }
    }

    /// 테마별 색 모음. `TCColor` 가 지금 고른 테마의 팔레트를 토큰으로 내보낸다.
    var palette: TCThemePalette {
        switch self {
        case .lilac:
            return TCThemePalette(
                background: Color(hex: 0xFCFBFE),
                surface: Color(hex: 0xFFFFFF),
                surfaceMuted: Color(hex: 0xF5F4F8),
                accent: Color(hex: 0x6B52D6),
                accentSoft: Color(hex: 0xECE5FF),
                accentMid: Color(hex: 0xB5A4F0),
                accentBorder: Color(hex: 0xDCD2F7),
                cardBorder: Color(hex: 0xD3C4F4),
                secondary: Color(hex: 0xD9805C),
                secondarySoft: Color(hex: 0xFDEDE4),
                secondaryStrong: Color(hex: 0xA0522D),
                divider: Color(hex: 0xECE8F4),
                chartGrid: Color(hex: 0xE9E5F2),
                heatFuture: Color(hex: 0xF5F3FA),
                heatLevels: [
                    Color(hex: 0xF1EEF9),
                    Color(hex: 0xC4B4F5),
                    Color(hex: 0x9B83E6),
                    Color(hex: 0x6B52D6),
                ]
            )
        case .pink:
            // 밀키 연핑크(딸기우유). 카드와 장식은 부드러운 밀키 핑크,
            // 글자·주요 버튼은 같은 색 계열에서 읽기 좋게 조금 진한 로즈를 쓴다.
            return TCThemePalette(
                background: Color(hex: 0xFFFBFD),
                surface: Color(hex: 0xFFFFFF),
                surfaceMuted: Color(hex: 0xF7F3F5),
                accent: Color(hex: 0xA4526F),
                accentSoft: Color(hex: 0xFDF0F3),
                accentMid: Color(hex: 0xD688A2),
                accentBorder: Color(hex: 0xF3D2DC),
                cardBorder: Color(hex: 0xECBDCE),
                secondary: Color(hex: 0xD98F63),
                secondarySoft: Color(hex: 0xFDEEE4),
                secondaryStrong: Color(hex: 0x9E5A34),
                divider: Color(hex: 0xF2E8EC),
                chartGrid: Color(hex: 0xEFE4E8),
                heatFuture: Color(hex: 0xFDF7F9),
                heatLevels: [
                    Color(hex: 0xFDF4F6),
                    Color(hex: 0xF5CAD6),
                    Color(hex: 0xE3A2B8),
                    Color(hex: 0xA4526F),
                ]
            )
        case .blue:
            // 밀키 블루(하늘우유). 카드와 장식은 부드러운 밀키 하늘색,
            // 글자·주요 버튼은 같은 색 계열에서 읽기 좋게 조금 진한 하늘색이다.
            return TCThemePalette(
                background: Color(hex: 0xFAFCFF),
                surface: Color(hex: 0xFFFFFF),
                surfaceMuted: Color(hex: 0xF3F5F9),
                accent: Color(hex: 0x3A6CB8),
                accentSoft: Color(hex: 0xECF4FC),
                accentMid: Color(hex: 0x6B9AD6),
                accentBorder: Color(hex: 0xCFE2F5),
                cardBorder: Color(hex: 0xBED5EF),
                secondary: Color(hex: 0xD9805C),
                secondarySoft: Color(hex: 0xFDEDE4),
                secondaryStrong: Color(hex: 0xA0522D),
                divider: Color(hex: 0xE8F0F8),
                chartGrid: Color(hex: 0xE3EDF7),
                heatFuture: Color(hex: 0xF5F9FD),
                heatLevels: [
                    Color(hex: 0xF5FAFE),
                    Color(hex: 0xBFD9F4),
                    Color(hex: 0x8FB4E4),
                    Color(hex: 0x3A6CB8),
                ]
            )
        case .mint:
            // 밀키 연두(말차우유). 카드와 장식은 부드러운 밀키 세이지,
            // 글자·주요 버튼은 같은 색 계열에서 읽기 좋게 조금 진한 세이지다.
            return TCThemePalette(
                background: Color(hex: 0xF9FDFA),
                surface: Color(hex: 0xFFFFFF),
                surfaceMuted: Color(hex: 0xF1F5F2),
                accent: Color(hex: 0x407859),
                accentSoft: Color(hex: 0xEEF6F0),
                accentMid: Color(hex: 0x72AB8A),
                accentBorder: Color(hex: 0xD3E6DA),
                cardBorder: Color(hex: 0xBFDCC9),
                secondary: Color(hex: 0xCE8A5D),
                secondarySoft: Color(hex: 0xFCEFE0),
                secondaryStrong: Color(hex: 0x9E5A34),
                divider: Color(hex: 0xE5EFE9),
                chartGrid: Color(hex: 0xE0ECE5),
                heatFuture: Color(hex: 0xF5FAF7),
                heatLevels: [
                    Color(hex: 0xF3F9F5),
                    Color(hex: 0xB8DCC6),
                    Color(hex: 0x8EC1A5),
                    Color(hex: 0x407859),
                ]
            )
        case .lemon:
            // 밀키 레몬(바나나우유). 밝은 밀키 버터빛 카드와, 종이 위에서 글자가 또렷한 앰버골드 포인트.
            return TCThemePalette(
                background: Color(hex: 0xFFFDF7),
                surface: Color(hex: 0xFFFFFF),
                surfaceMuted: Color(hex: 0xF6F4EC),
                accent: Color(hex: 0x8F6800),
                accentSoft: Color(hex: 0xFFF9E6),
                accentMid: Color(hex: 0xC9A23F),
                accentBorder: Color(hex: 0xF1E3B8),
                cardBorder: Color(hex: 0xE7D195),
                secondary: Color(hex: 0xD27A5A),
                secondarySoft: Color(hex: 0xFDEFE8),
                secondaryStrong: Color(hex: 0x9E5239),
                divider: Color(hex: 0xF2EDE0),
                chartGrid: Color(hex: 0xEFEADA),
                heatFuture: Color(hex: 0xFCFAF1),
                heatLevels: [
                    Color(hex: 0xFFFCF0),
                    Color(hex: 0xFFE99A),
                    Color(hex: 0xEDCB65),
                    Color(hex: 0x8F6800),
                ]
            )
        }
    }
}

/// 한 테마의 색상 묶음.
struct TCThemePalette {
    /// 화면 바탕 — 아주 밝은 종이빛
    let background: Color
    /// 기본 카드 표면
    let surface: Color
    /// 비활성 영역·배지 표면
    let surfaceMuted: Color
    /// 진한 포인트 — 작은 글자·아이콘·주요 버튼 (바탕 위에서 또렷하게 읽히는 농도)
    let accent: Color
    /// 은은한 포인트 — 카드 채움
    let accentSoft: Color
    /// 부드러운 포인트 — 장식 아이콘·그래프 기본 막대
    let accentMid: Color
    /// 선택 테두리·옅은 선
    let accentBorder: Color
    /// 바탕과 비슷한 카드(비활성·보조 표면)에 두르는 테두리 — 테마 색에 맞춘다
    let cardBorder: Color
    /// 보조 포인트 (그때의 뿌듯·안내 배너 등)
    let secondary: Color
    let secondarySoft: Color
    let secondaryStrong: Color
    let divider: Color
    let chartGrid: Color
    let heatFuture: Color
    /// 한 해 뿌듯 지도 칸 색 [기록 없음, 1개, 2개, 3개 이상].
    /// 하루 1개만 남겨도 잘 보이도록 1단계부터 중간 톤을 쓴다.
    let heatLevels: [Color]
}
