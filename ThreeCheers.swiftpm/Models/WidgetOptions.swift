import Foundation

// 홈 화면 · 잠금 화면 위젯의 '위젯 편집' 선택지 (앱과 위젯 확장이 함께 컴파일한다: ci/project.yml).
// 위젯 확장의 AppEnum(WidgetConfigurationIntent 매개변수)은 이 값으로 바꿔 쓴다.

/// 위젯 색: 앱 테마를 따르거나 테마 하나를 고정한다
enum WidgetThemeChoice: String, CaseIterable, Codable {
    case app
    case lilac
    case pink
    case blue
    case mint
    case lemon

    var title: String {
        switch self {
        case .app: return String(localized: "앱 테마 따르기", bundle: .l10n, locale: L10n.locale)
        case .lilac: return String(localized: "라일락", bundle: .l10n, locale: L10n.locale)
        case .pink: return String(localized: "연핑크", bundle: .l10n, locale: L10n.locale)
        case .blue: return String(localized: "연블루", bundle: .l10n, locale: L10n.locale)
        case .mint: return String(localized: "연두", bundle: .l10n, locale: L10n.locale)
        case .lemon: return String(localized: "레몬", bundle: .l10n, locale: L10n.locale)
        }
    }

    /// 실제로 그릴 테마. '앱 테마 따르기'면 앱이 요약에 남긴 테마 (없으면 라일락)
    func resolved(appThemeRaw: String) -> AppTheme {
        if self == .app { return AppTheme(rawValue: appThemeRaw) ?? .lilac }
        return AppTheme(rawValue: rawValue) ?? .lilac
    }
}

/// 위젯을 눌렀을 때 열 화면
enum WidgetTapTarget: String, CaseIterable, Codable {
    case write
    case home
    case garden

    var title: String {
        switch self {
        case .write: return String(localized: "바로 쓰기", bundle: .l10n, locale: L10n.locale)
        case .home: return String(localized: "홈", bundle: .l10n, locale: L10n.locale)
        case .garden: return String(localized: "이달의 정원", bundle: .l10n, locale: L10n.locale)
        }
    }

    var url: URL { PpudutDeepLink.url(for: self) }
}

/// 위젯이 여는 앱 주소. ppudut://write (홈 + 글 작성 시트), ppudut://home, ppudut://garden (결산 이번 달 정원), ppudut://summary
enum PpudutDeepLink {
    static let scheme = "ppudut"

    static func url(for target: WidgetTapTarget) -> URL {
        URL(string: "\(scheme)://\(target.rawValue)")!
    }

    static let write = url(for: .write)
}

/// 빠른 뿌듯 위젯의 칩 세 자리 기본값 (위젯 편집에서 각각 바꿀 수 있다)
enum WidgetChipDefaults {
    static let first = "water"
    static let second = "task"
    static let third = "walk"

    /// 고른 칩 id 세 개를 실제 칩으로. 지웠거나 숨긴 칩·모르는 id 는 아직 안 쓴 칩(기본 칩 순서 먼저)으로 채운다.
    /// - Parameter available: 지금 보이는 칩 (`QuickChipStore.visibleChips`)
    static func chips(_ ids: [String], available: [QuickPraiseChip]) -> [QuickPraiseChip] {
        guard !available.isEmpty else { return [] }
        var used = Set<String>()
        var result: [QuickPraiseChip] = []
        let chosen = Array(ids.prefix(3))
        var fallbackOrder: [QuickPraiseChip] = []
        for id in [first, second, third] {
            if let chip = available.first(where: { $0.id == id }) { fallbackOrder.append(chip) }
        }
        fallbackOrder.append(contentsOf: available)
        for id in chosen {
            if let chip = available.first(where: { $0.id == id }), !used.contains(chip.id) {
                result.append(chip)
                used.insert(chip.id)
                continue
            }
            // 다른 자리에서 고른 칩은 아껴 두고, 그래도 없으면 아무 남은 칩
            var spare = fallbackOrder.first(where: { !used.contains($0.id) && !chosen.contains($0.id) })
            if spare == nil { spare = fallbackOrder.first(where: { !used.contains($0.id) }) }
            if let spare {
                result.append(spare)
                used.insert(spare.id)
            }
        }
        return result
    }

    /// 기본 세 자리 (칩 1·2·3번 기본값)
    static var ids: [String] { [first, second, third] }
}
