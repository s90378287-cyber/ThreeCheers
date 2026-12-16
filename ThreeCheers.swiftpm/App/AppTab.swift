import Foundation
import Observation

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

/// 위젯 주소로 열 때 화면에 전할 부탁 (결산이 아직 만들어지기 전이어도 남아 있다가 처리된다)
@Observable
final class AppRouter {
    static let shared = AppRouter()

    /// '이달의 정원'으로 열어 달라는 부탁 횟수 (결산이 바뀐 값을 보고 월간 · 이번 달로 돌린다)
    private(set) var gardenRequests = 0
    @ObservationIgnored private var handledGardenRequests = 0

    func requestGarden() { gardenRequests += 1 }

    /// 아직 처리하지 않은 '이달의 정원' 부탁이 있으면 true (한 번만)
    func takeGardenRequest() -> Bool {
        guard handledGardenRequests < gardenRequests else { return false }
        handledGardenRequests = gardenRequests
        return true
    }
}
