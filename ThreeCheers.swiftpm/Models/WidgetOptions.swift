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
        case .app: return "앱 테마 따르기"
        case .lilac: return "라일락"
        case .pink: return "연핑크"
        case .blue: return "연블루"
        case .mint: return "연두"
        case .lemon: return "레몬"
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
        case .write: return "바로 쓰기"
        case .home: return "홈"
        case .garden: return "이달의 정원"
        }
    }

    var url: URL { PpudutDeepLink.url(for: self) }
}

/// 위젯이 여는 앱 주소. ppudut://write (기록하기), ppudut://home, ppudut://garden (결산 이번 달 정원), ppudut://summary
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

    /// 고른 칩 id 세 개를 실제 칩으로. 모르는 id 는 기본 칩으로 채운다.
    static func chips(_ ids: [String]) -> [QuickPraiseChip] {
        let fallback = [first, second, third]
        return ids.prefix(3).enumerated().compactMap { index, id in
            QuickPraiseChip.chip(id: id) ?? QuickPraiseChip.chip(id: fallback[min(index, fallback.count - 1)])
        }
    }
}
