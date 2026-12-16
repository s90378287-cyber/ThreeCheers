import Foundation

/// 하단 탭 메뉴
enum AppTab: String, CaseIterable, Identifiable {
    case home
    case calendar
    case compose
    case summary
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "홈"
        case .calendar: return "캘린더"
        case .compose: return "기록하기"
        case .summary: return "결산"
        case .settings: return "설정"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .calendar: return "calendar"
        case .compose: return "square.and.pencil"
        case .summary: return "chart.bar"
        case .settings: return "gearshape"
        }
    }
}

extension AppTab {
    /// 위젯 딥링크: ppudut://home, ppudut://summary 처럼 주소의 host 가 탭 이름이다
    init?(deepLink url: URL) {
        guard url.scheme == "ppudut", let host = url.host, let tab = AppTab(rawValue: host) else { return nil }
        self = tab
    }
}
