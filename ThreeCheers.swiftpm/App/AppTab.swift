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
