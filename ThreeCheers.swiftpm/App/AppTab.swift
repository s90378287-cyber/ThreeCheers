import Foundation
import Observation

/// 하단 탭 메뉴 (홈 · 캘린더 · 결산 · 설정). 글 기록은 홈의 기록 버튼·3칸·위젯 '바로 쓰기'로 연다.
enum AppTab: String, CaseIterable, Identifiable {
    case home
    case calendar
    case summary
    case settings

    var id: String { rawValue }

    /// 마지막으로 본 탭 (앱 언어를 바꿔 화면을 새로 만들 때 그대로 돌아온다. 앱을 다시 켜면 처음 탭)
    static var lastSelected: AppTab?

    var title: String {
        switch self {
        case .home: return String(localized: "홈", bundle: .l10n, locale: L10n.locale)
        case .calendar: return String(localized: "캘린더", bundle: .l10n, locale: L10n.locale)
        case .summary: return String(localized: "결산", bundle: .l10n, locale: L10n.locale)
        case .settings: return String(localized: "설정", bundle: .l10n, locale: L10n.locale)
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .calendar: return "calendar"
        case .summary: return "chart.bar"
        case .settings: return "gearshape"
        }
    }
}

extension AppTab {
    /// 위젯 딥링크. host 가 탭 이름이거나 위젯 바로가기 이름이다.
    /// ppudut://home · ppudut://summary · ppudut://write (홈 + 글 작성 시트) · ppudut://garden (결산의 이번 달 정원)
    init?(deepLink url: URL) {
        guard url.scheme == PpudutDeepLink.scheme, let host = url.host else { return nil }
        if let target = WidgetTapTarget(rawValue: host) {
            switch target {
            case .write: self = .home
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

    /// 홈에서 글 작성 시트를 바로 열어야 하는 주소인지 (위젯 '바로 쓰기')
    static func opensComposer(_ url: URL) -> Bool {
        url.scheme == PpudutDeepLink.scheme && url.host == WidgetTapTarget.write.rawValue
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

    /// '바로 쓰기'로 글 작성 시트를 열어 달라는 부탁 횟수 (홈이 바뀐 값을 보고 시트를 연다).
    /// 캡처용 `-openComposer YES` 로 켜면 처음부터 부탁 1개가 남아 있다.
    private(set) var composerRequests = LaunchOptions.opensComposer ? 1 : 0
    @ObservationIgnored private var handledComposerRequests = 0

    /// 앱이 잠겨 있을 때 받은 '바로 쓰기' 부탁 (잠금을 연 뒤에 `releaseHeldRequests()` 로 넘긴다)
    @ObservationIgnored private var heldComposerRequests = 0

    func requestComposer() {
        // 잠금 화면 뒤에서 작성 시트가 먼저 열리지 않게, 잠겨 있으면 보관했다가 연 뒤에 처리한다
        if AppLockManager.shared.isLocked {
            heldComposerRequests += 1
            return
        }
        composerRequests += 1
    }

    /// 잠금을 연 뒤 부른다: 보관한 '바로 쓰기' 부탁을 홈에 넘긴다
    func releaseHeldRequests() {
        guard heldComposerRequests > 0 else { return }
        heldComposerRequests = 0
        composerRequests += 1
    }

    /// 아직 처리하지 않은 '바로 쓰기' 부탁이 있는지 (처리하지는 않는다)
    var hasPendingComposerRequest: Bool { handledComposerRequests < composerRequests }

    /// 아직 처리하지 않은 '바로 쓰기' 부탁이 있으면 true (한 번만)
    func takeComposerRequest() -> Bool {
        guard handledComposerRequests < composerRequests else { return false }
        handledComposerRequests = composerRequests
        return true
    }
}
