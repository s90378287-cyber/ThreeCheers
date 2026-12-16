import SwiftUI

/// 꽃 그림 색 토큰.
///
/// 꽃마다 고유한 색 계열(분홍·보라·파랑·노랑·주황·빨강·흰색)을 갖고,
/// 지금 테마의 밀키 파스텔 색을 살짝 섞어(꽃잎 16%, 잎·흙 30%) 테마를 바꾸면 꽃잎·꽃심·잎·흙 색이 함께 바뀐다.
/// 꽃 그림은 이 파일의 색만 쓴다 (화면에서 색 값을 직접 쓰지 않는다).
enum TCFlowerPalette {
    /// 지금 고른 테마로 칠한 꽃 색
    static func paint(for flower: GardenFlower, theme: AppTheme = ThemeManager.shared.selected) -> TCFlowerPaint {
        let tint = TCRGB(hex: tintHex(theme))
        let base = baseHexes(flower)
        func make(_ hex: UInt32, _ amount: Double = 0.16) -> Color {
            TCRGB(hex: hex).mixed(with: tint, by: amount).color
        }
        return TCFlowerPaint(
            petal: make(base.petal),
            petalLight: TCRGB(hex: base.petal).mixed(with: TCRGB(hex: 0xFFFFFF), by: 0.45).mixed(with: tint, by: 0.1).color,
            petalShade: make(base.shade, 0.12),
            petalAlt: make(base.alt),
            center: make(base.center, 0.1),
            centerDot: make(base.dot, 0.08),
            bud: make(base.bud),
            line: TCRGB(hex: base.shade).mixed(with: TCRGB(hex: 0x3D3A4B), by: 0.18).color
        )
    }

    /// 잎·줄기·흙·반짝이 색 (테마 색을 30% 섞는다)
    static func garden(theme: AppTheme = ThemeManager.shared.selected) -> TCGardenPaint {
        let tint = TCRGB(hex: tintHex(theme))
        let paper = TCRGB(hex: paperHex(theme))
        return TCGardenPaint(
            leaf: TCRGB(hex: 0x93C49F).mixed(with: tint, by: 0.3).color,
            leafShade: TCRGB(hex: 0x6A9E7B).mixed(with: tint, by: 0.28).color,
            leafLight: TCRGB(hex: 0xC5E3CB).mixed(with: tint, by: 0.22).color,
            stem: TCRGB(hex: 0x7DB08B).mixed(with: tint, by: 0.3).color,
            soil: paper.mixed(with: TCRGB(hex: 0xC8A383), by: 0.3).mixed(with: tint, by: 0.12).color,
            soilShade: paper.mixed(with: TCRGB(hex: 0xA9805F), by: 0.34).mixed(with: tint, by: 0.12).color,
            sparkle: TCRGB(hex: 0xF6CF5B).mixed(with: tint, by: 0.15).color,
            ground: paper.mixed(with: tint, by: 0.1).color,
            paper: paper.color,
            wrap: TCRGB(hex: 0xFFFFFF).mixed(with: tint, by: 0.28).color,
            wrapShade: TCRGB(hex: 0xFFFFFF).mixed(with: tint, by: 0.5).color,
            ribbon: tint.mixed(with: TCRGB(hex: 0x3D3A4B), by: 0.12).color,
            ribbonLight: tint.mixed(with: TCRGB(hex: 0xFFFFFF), by: 0.25).color,
            sage: TCRGB(hex: 0x9DB8AE).mixed(with: tint, by: 0.18).color,
            sageLight: TCRGB(hex: 0xCFE0D8).mixed(with: tint, by: 0.14).color,
            wrapInner: TCRGB(hex: 0x6E6A7C).mixed(with: tint, by: 0.45).color
        )
    }

    /// 테마의 밀키 파스텔 색 (각 테마 accentMid 와 같은 값)
    private static func tintHex(_ theme: AppTheme) -> UInt32 {
        switch theme {
        case .lilac: return 0xB5A4F0
        case .pink: return 0xD688A2
        case .blue: return 0x6B9AD6
        case .mint: return 0x72AB8A
        case .lemon: return 0xC9A23F
        }
    }

    /// 테마 바탕 종이빛 (각 테마 background 와 같은 값)
    private static func paperHex(_ theme: AppTheme) -> UInt32 {
        switch theme {
        case .lilac: return 0xFCFBFE
        case .pink: return 0xFFFBFD
        case .blue: return 0xFAFCFF
        case .mint: return 0xF9FDFA
        case .lemon: return 0xFFFDF7
        }
    }

    private struct Base {
        let petal: UInt32
        let shade: UInt32
        let alt: UInt32
        let center: UInt32
        let dot: UInt32
        let bud: UInt32
    }

    /// 꽃별 기본 색 (테마를 섞기 전)
    private static func baseHexes(_ flower: GardenFlower) -> Base {
        switch flower {
        case .cherry:
            return Base(petal: 0xF7C3D2, shade: 0xE590AB, alt: 0xFBDDE6, center: 0xF3C552, dot: 0xC7803A, bud: 0xF1A7BE)
        case .tulip:
            return Base(petal: 0xF39AA8, shade: 0xD9606F, alt: 0xF7B9C1, center: 0xF6D27A, dot: 0xB25562, bud: 0xEE8797)
        case .sunflower:
            return Base(petal: 0xF8D25E, shade: 0xE3A634, alt: 0xFBE38E, center: 0x8C5B35, dot: 0x5A3820, bud: 0xF3C651)
        case .daisy:
            return Base(petal: 0xFFFFFF, shade: 0xCFCBE0, alt: 0xF6F4FB, center: 0xF5C84C, dot: 0xD39528, bud: 0xE9E6F2)
        case .lavender:
            return Base(petal: 0xB59DE2, shade: 0x8A6DC8, alt: 0xCDBDF0, center: 0x9F86D8, dot: 0x6F55AE, bud: 0xA88FDA)
        case .cosmos:
            return Base(petal: 0xF4A8C6, shade: 0xD97AA2, alt: 0xF8C6DA, center: 0xF2C34F, dot: 0xC3852D, bud: 0xEC92B6)
        case .hydrangea:
            return Base(petal: 0xA9C4F1, shade: 0x7C99D9, alt: 0xC6B2EE, center: 0xF4F1FF, dot: 0x8E7FD0, bud: 0xB3C2EE)
        case .zinnia:
            return Base(petal: 0xF7A66B, shade: 0xE2684E, alt: 0xF68C6B, center: 0xF5CE58, dot: 0xB0602E, bud: 0xF08A60)
        case .rose:
            return Base(petal: 0xEC7E9C, shade: 0xC24C70, alt: 0xF3A2B7, center: 0xB14467, dot: 0x8E2F50, bud: 0xE06A8C)
        case .dandelion:
            return Base(petal: 0xFAF5E2, shade: 0xB4AA92, alt: 0xFFFDF4, center: 0xD8B163, dot: 0x9E8559, bud: 0xF5D04E)
        case .carnation:
            return Base(petal: 0xF6ABC0, shade: 0xDE7495, alt: 0xFAC9D6, center: 0xE98FAA, dot: 0xC75A7D, bud: 0xF09AB2)
        case .camellia:
            return Base(petal: 0xEA6B75, shade: 0xC5434F, alt: 0xF28C93, center: 0xF5CF58, dot: 0xD49A2A, bud: 0xE05C68)
        case .freesia:
            return Base(petal: 0xF9DC72, shade: 0xE0AE3A, alt: 0xFBEAA6, center: 0xF0BE48, dot: 0xC48A28, bud: 0xEFCB5A)
        case .forgetMeNot:
            return Base(petal: 0xA6CDF2, shade: 0x6E9FD8, alt: 0xC4DEF7, center: 0xF6D35A, dot: 0xDDA437, bud: 0xD3B8E6)
        case .lilyOfTheValley:
            return Base(petal: 0xFFFFFF, shade: 0xCFD8CB, alt: 0xF4F7EF, center: 0xC9D8B8, dot: 0x93AD80, bud: 0xEDF2E4)
        case .magnolia:
            return Base(petal: 0xFAEAE4, shade: 0xE2A9B6, alt: 0xFFF7EE, center: 0xE6C37C, dot: 0xB08652, bud: 0xEEC7CE)
        case .babysBreath:
            return Base(petal: 0xFFFFFF, shade: 0xD8D3E2, alt: 0xF7F5FB, center: 0xEDE8F3, dot: 0xB7AEC9, bud: 0xF1EEF6)
        case .forsythia:
            return Base(petal: 0xF7CE36, shade: 0xD89E1C, alt: 0xFADE72, center: 0xE8AF2A, dot: 0x8C6B45, bud: 0xF0C23B)
        case .anemone:
            return Base(petal: 0xB79DE6, shade: 0x8A69CE, alt: 0xF4EEFF, center: 0x2F3062, dot: 0x1D1E46, bud: 0xA389DA)
        case .peony:
            return Base(petal: 0xF6B6C7, shade: 0xDD86A0, alt: 0xFAD2DC, center: 0xF2D27A, dot: 0xD49E48, bud: 0xEFA1B6)
        case .lotus:
            return Base(petal: 0xF8CEDB, shade: 0xE08EAA, alt: 0xFFF3F6, center: 0xEFD36C, dot: 0xB59F45, bud: 0xF1B5C8)
        case .morningGlory:
            return Base(petal: 0x7D8EE0, shade: 0x5162C2, alt: 0xA7B4F0, center: 0xF7F4FF, dot: 0xE6D06A, bud: 0x8A8BD6)
        case .plumBlossom:
            return Base(petal: 0xE9769A, shade: 0xC74A71, alt: 0xF19BB4, center: 0xF4CF5E, dot: 0x6E4A3E, bud: 0xD96288)
        case .canola:
            return Base(petal: 0xF8E04A, shade: 0xDBB628, alt: 0xFBEC8A, center: 0xE6BD2E, dot: 0xB38E1C, bud: 0xC6D46A)
        }
    }
}

/// 꽃 한 종류의 색 묶음
struct TCFlowerPaint {
    /// 꽃잎 기본색
    let petal: Color
    /// 꽃잎 끝의 밝은 물빛
    let petalLight: Color
    /// 꽃잎 밑동·겹친 그늘 (한 톤 진한 색)
    let petalShade: Color
    /// 섞어 칠하는 두 번째 꽃잎색 (수국 보라, 백일홍 빨강 등)
    let petalAlt: Color
    let center: Color
    /// 꽃심 위 점·씨앗·꽃가루
    let centerDot: Color
    /// 봉오리 색
    let bud: Color
    /// 아주 가는 테두리 (꽃잎보다 한 톤 진한 색, 검정 아님)
    let line: Color
}

/// 잎·줄기·흙·포장지 색 묶음
struct TCGardenPaint {
    let leaf: Color
    let leafShade: Color
    let leafLight: Color
    let stem: Color
    let soil: Color
    let soilShade: Color
    let sparkle: Color
    /// 정원 칸 바탕 (종이빛보다 살짝 진한 톤)
    let ground: Color
    /// 종이빛 바탕 #FCFBFE (테마별)
    let paper: Color
    /// 꽃다발 포장지
    let wrap: Color
    let wrapShade: Color
    let ribbon: Color
    let ribbonLight: Color
    /// 유칼립투스처럼 푸른 회녹색 잎 (꽃다발 풀)
    let sage: Color
    let sageLight: Color
    /// 포장지 안쪽 그림자
    let wrapInner: Color
}

/// 색 섞기용 sRGB 값 (iOS 17 에는 `Color.mix` 가 없어 직접 계산한다)
struct TCRGB: Equatable {
    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init(hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    /// amount 0 = 그대로, 1 = other
    func mixed(with other: TCRGB, by amount: Double) -> TCRGB {
        let t = min(max(amount, 0), 1)
        return TCRGB(
            red: red + (other.red - red) * t,
            green: green + (other.green - green) * t,
            blue: blue + (other.blue - blue) * t
        )
    }

    var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: 1) }
}
