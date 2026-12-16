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
    /// 위젯 딥링크. host 가 탭 이름이거나 위젯 바로가기 이름이다.
    /// ppudut://home · ppudut://summary · ppudut://write (기록하기) · ppudut://garden (결산의 이번 달 정원)
    init?(deepLink url: URL) {
        guard url.scheme == PpudutDeepLink.scheme, let host = url.host else { return nil }
        if let target = WidgetTapTarget(rawValue: host) {
            switch target {
            case .write: self = .compose
            case .home: self = .home
            case .garden: self = .summary
            }
            return
        }
        guard let tab = AppTab(rawValue: host) else { return nil }
        self = tab
    }

    /// 결산을 이번 달 정원(월간 · 이번 달)으로 맞춰 열어야 하는 주소인지
    static func opensGarden(_ url: URL) -> Bool {
        url.scheme == PpudutDeepLink.scheme && url.host == WidgetTapTarget.garden.rawValue
    }
}

extension Notification.Name {
    /// 위젯 '이달의 정원'을 눌러 열었을 때: 결산을 월간 · 이번 달로 돌린다
    static let ppudutShowGarden = Notification.Name("ppudut.showGarden")
}
