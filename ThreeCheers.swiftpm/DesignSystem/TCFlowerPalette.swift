import SwiftUI

/// 꽃 그림 색 토큰 (앱 아이콘 V1 의 굵은 선 카툰 스타일).
///
/// - 외곽선: 모든 꽃·잎·줄기·흙이 같은 짙은 먹갈색 `outlineHex` 를 쓴다 (테마와 상관없이 고정).
/// - 채움: 꽃마다 고유한 채도 있는 파스텔 한 가지 (노랑·코럴핑크·라일락·스카이·민트 계열), 순원색은 쓰지 않는다.
///   지금 테마의 밀키 파스텔 색을 살짝 섞어(꽃잎 8%, 잎·흙 12%) 테마를 바꾸면 꽃·잎·흙 색이 함께 조금씩 바뀐다.
/// - 얼굴: 볼터치(분홍)·입 속(코럴) 색도 여기서 정한다.
/// 꽃 그림은 이 파일의 색만 쓴다 (화면에서 색 값을 직접 쓰지 않는다).
enum TCFlowerPalette {
    /// 굵은 외곽선·눈·입선 색 (짙은 먹갈색)
    static let outlineHex: UInt32 = 0x3A2C25
    /// 꽃다발 크라프트지 (밝은 겉면 · 안쪽/그림자). 테마를 섞지 않는다.
    static let kraftHex: UInt32 = 0xE3C29B
    static let kraftShadeHex: UInt32 = 0xCEAA80

    /// 지금 고른 테마로 칠한 꽃 색
    static func paint(for flower: GardenFlower, theme: AppTheme = ThemeManager.shared.selected) -> TCFlowerPaint {
        let tint = TCRGB(hex: tintHex(theme))
        let base = baseHexes(flower)
        func make(_ hex: UInt32, _ amount: Double = 0.08) -> Color {
            TCRGB(hex: hex).mixed(with: tint, by: amount).color
        }
        return TCFlowerPaint(
            petal: make(base.petal),
            petalLight: TCRGB(hex: base.petal).mixed(with: TCRGB(hex: 0xFFFFFF), by: 0.62).color,
            petalShade: make(base.shade, 0.06),
            petalAlt: make(base.alt),
            center: make(base.center, 0.05),
            centerDot: make(base.dot, 0.05),
            bud: make(base.bud),
            line: TCRGB(hex: outlineHex).color,
            blush: TCRGB(hex: 0xF7949F).mixed(with: tint, by: 0.06).color,
            mouth: TCRGB(hex: 0xEE6A6E).color
        )
    }

    /// 잎·줄기·흙·반짝이 색 (테마 색을 12% 섞는다)
    static func garden(theme: AppTheme = ThemeManager.shared.selected) -> TCGardenPaint {
        let tint = TCRGB(hex: tintHex(theme))
        let paper = TCRGB(hex: paperHex(theme))
        return TCGardenPaint(
            leaf: TCRGB(hex: 0x86C25E).mixed(with: tint, by: 0.12).color,
            leafShade: TCRGB(hex: 0x68A646).mixed(with: tint, by: 0.1).color,
            leafLight: TCRGB(hex: 0xC2E3A6).mixed(with: tint, by: 0.1).color,
            stem: TCRGB(hex: 0x7DBB58).mixed(with: tint, by: 0.12).color,
            soil: TCRGB(hex: 0xA77A5C).mixed(with: tint, by: 0.12).color,
            soilShade: TCRGB(hex: 0x7F5842).mixed(with: tint, by: 0.1).color,
            sparkle: TCRGB(hex: 0xFFD23F).mixed(with: tint, by: 0.06).color,
            ground: paper.mixed(with: tint, by: 0.1).color,
            paper: paper.color,
            // 꽃다발 포장지는 테마와 상관없이 크라프트지 색 고정, 리본만 테마 파스텔 색을 따른다
            wrap: TCRGB(hex: kraftHex).color,
            wrapShade: TCRGB(hex: kraftShadeHex).color,
            ribbon: tint.mixed(with: TCRGB(hex: 0xFFFFFF), by: 0.18).color,
            ribbonLight: tint.mixed(with: TCRGB(hex: 0xFFFFFF), by: 0.55).color,
            sage: TCRGB(hex: 0x9CCBB3).mixed(with: tint, by: 0.1).color,
            sageLight: TCRGB(hex: 0xCFE8DA).mixed(with: tint, by: 0.1).color,
            wrapInner: TCRGB(hex: 0x6E6A7C).mixed(with: tint, by: 0.45).color,
            outline: TCRGB(hex: outlineHex).color,
            blush: TCRGB(hex: 0xF7949F).mixed(with: tint, by: 0.06).color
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

    /// 꽃별 기본 색 (테마를 섞기 전). center 는 얼굴이 놓이는 꽃심·컵 색.
    private static func baseHexes(_ flower: GardenFlower) -> Base {
        switch flower {
        case .cherry:
            return Base(petal: 0xF9B4C9, shade: 0xEE90AE, alt: 0xFCD0DD, center: 0xFFEFC2, dot: 0xE9A05C, bud: 0xF6A0BC)
        case .tulip:
            return Base(petal: 0xFFD65A, shade: 0xFBC042, alt: 0xFFE38A, center: 0xFFD65A, dot: 0xF0A43A, bud: 0xFFCB45)
        case .sunflower:
            return Base(petal: 0xFFD03E, shade: 0xF6B22C, alt: 0xFFE07A, center: 0xF2A452, dot: 0xC9733A, bud: 0xF8C63A)
        case .daisy:
            return Base(petal: 0xFFFFFF, shade: 0xE9E4F2, alt: 0xFAF8FF, center: 0xFFD54A, dot: 0xE8A93A, bud: 0xF2EFF8)
        case .lavender:
            return Base(petal: 0xBCA3EE, shade: 0x9C82DE, alt: 0xD3C3F7, center: 0xC6B0F2, dot: 0x8468CC, bud: 0xB096EA)
        case .cosmos:
            return Base(petal: 0xF7A1C4, shade: 0xE980AA, alt: 0xFBC3D9, center: 0xFFD25A, dot: 0xE39A3B, bud: 0xF290B8)
        case .hydrangea:
            return Base(petal: 0xA6CBF5, shade: 0x86B0EA, alt: 0xC9B6F3, center: 0xB8D7F8, dot: 0x8EA3E2, bud: 0xB6CBF2)
        case .zinnia:
            return Base(petal: 0xEE74A8, shade: 0xD95A8F, alt: 0xF69CC3, center: 0xFFD45E, dot: 0xE59439, bud: 0xE8679D)
        case .rose:
            return Base(petal: 0xF7918F, shade: 0xEA7479, alt: 0xFAB0AA, center: 0xF9A19E, dot: 0xD85F68, bud: 0xF08287)
        case .dandelion:
            return Base(petal: 0xFFDA3E, shade: 0xF5BC2E, alt: 0xFFE77D, center: 0xFFC63A, dot: 0xE59B26, bud: 0xF3D54C)
        case .carnation:
            return Base(petal: 0xF8A6C0, shade: 0xEB84A3, alt: 0xFBC6D6, center: 0xFCC1D2, dot: 0xE07796, bud: 0xF39AB5)
        case .camellia:
            return Base(petal: 0xF4767F, shade: 0xE05B66, alt: 0xF7959B, center: 0xFFD860, dot: 0xE9A13A, bud: 0xEE6872)
        case .freesia:
            return Base(petal: 0xFFDC5E, shade: 0xF5BF3C, alt: 0xFFEA93, center: 0xFFE27A, dot: 0xF0A93A, bud: 0xF6D46B)
        case .forgetMeNot:
            return Base(petal: 0x9ECCF7, shade: 0x7AAEEC, alt: 0xC1DEF9, center: 0xFFE07A, dot: 0xF2B54A, bud: 0xC6B4EF)
        case .lilyOfTheValley:
            return Base(petal: 0xFFFFFF, shade: 0xE4ECDD, alt: 0xF7FBF2, center: 0xFFFFFF, dot: 0xB9D59E, bud: 0xEEF6E6)
        case .magnolia:
            return Base(petal: 0xFFF3E2, shade: 0xF7C6CF, alt: 0xFCDDE3, center: 0xFFF3E2, dot: 0xE9A9B6, bud: 0xF8D5DC)
        case .babysBreath:
            return Base(petal: 0xFFFFFF, shade: 0xEAE5F2, alt: 0xF4F0FA, center: 0xFFFFFF, dot: 0xD5C9E8, bud: 0xF4F1F9)
        case .forsythia:
            return Base(petal: 0xFFD43B, shade: 0xF3B227, alt: 0xFFE276, center: 0xFFB843, dot: 0xD98C25, bud: 0xF6CA3A)
        case .anemone:
            return Base(petal: 0xC4A7F1, shade: 0xA588E1, alt: 0xF7AECB, center: 0xFFF4E8, dot: 0x55488A, bud: 0xB79BEC)
        case .peony:
            return Base(petal: 0xF9B0C7, shade: 0xEF8FAF, alt: 0xFCCCDA, center: 0xFDD3E0, dot: 0xF0A1B8, bud: 0xF4A1BB)
        case .lotus:
            return Base(petal: 0xFABCD1, shade: 0xEE97B6, alt: 0xFDDDE8, center: 0xFCC8DA, dot: 0xE9B23F, bud: 0xF6ABC5)
        case .morningGlory:
            return Base(petal: 0x9D8FF1, shade: 0x7F70E1, alt: 0xBEB4F8, center: 0xFFFFFF, dot: 0xFFE38A, bud: 0x968BE8)
        case .plumBlossom:
            return Base(petal: 0xFFF5E3, shade: 0xF1DCC2, alt: 0xFFFAF0, center: 0xFFE59A, dot: 0xB98258, bud: 0xFBE6CF)
        case .canola:
            return Base(petal: 0xFFE24A, shade: 0xF5C631, alt: 0xFFEC85, center: 0xFFC93A, dot: 0xD9A126, bud: 0xBFDC70)
        }
    }
}

/// 꽃 한 종류의 색 묶음
struct TCFlowerPaint {
    /// 꽃잎 기본색 (플랫 채움)
    let petal: Color
    /// 아주 옅은 하이라이트 (꽃심·컵 왼쪽 위 1~2곳)
    let petalLight: Color
    /// 뒤쪽 꽃잎·겹친 꽃잎 (한 톤 진한 색)
    let petalShade: Color
    /// 두 번째 꽃잎색 (안쪽 겹꽃잎, 수국 라일락, 아네모네 분홍 등)
    let petalAlt: Color
    /// 얼굴이 놓이는 꽃심·컵 색
    let center: Color
    /// 꽃술·가지 같은 작은 장식 색
    let centerDot: Color
    /// 봉오리 색
    let bud: Color
    /// 굵은 외곽선·눈·입선 (모든 꽃이 같은 짙은 먹갈색)
    let line: Color
    /// 분홍 볼터치
    let blush: Color
    /// 웃는 입 속·코
    let mouth: Color
}

/// 잎·줄기·흙·포장지 색 묶음
struct TCGardenPaint {
    let leaf: Color
    let leafShade: Color
    let leafLight: Color
    let stem: Color
    let soil: Color
    /// 흙 알갱이 점
    let soilShade: Color
    let sparkle: Color
    /// 정원 칸 바탕 (종이빛보다 살짝 진한 톤)
    let ground: Color
    /// 종이빛 바탕 #FCFBFE (테마별)
    let paper: Color
    /// 꽃다발 크라프트지 겉면 · 안쪽 면 (테마와 상관없이 고정)
    let wrap: Color
    let wrapShade: Color
    /// 꽃다발 리본 (테마 파스텔)
    let ribbon: Color
    let ribbonLight: Color
    /// 유칼립투스처럼 푸른 회녹색 잎 (꽃다발 풀)
    let sage: Color
    let sageLight: Color
    /// 포장지 안쪽 그림자
    let wrapInner: Color
    /// 굵은 외곽선 (꽃과 같은 색)
    let outline: Color
    /// 새싹·리본 볼터치
    let blush: Color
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
