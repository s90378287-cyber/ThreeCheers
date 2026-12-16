import Foundation

/// 화면 캡처용 실행 옵션 (DEBUG 빌드에서만 동작).
///
/// GitHub Actions 가 시뮬레이터에서 각 탭을 캡처할 때 실행 인자로 넘긴다.
///   예) 앱 실행 인자: -startTab calendar
///       앱 실행 인자: -startTab compose -openComposer YES
/// 실행 인자는 UserDefaults 의 인자 영역으로 들어오므로 UserDefaults 로 읽는다.
/// 릴리스(App Store) 빌드에서는 항상 기본값을 쓴다. 가짜 기록은 넣지 않는다.
enum LaunchOptions {
    static var initialTab: AppTab {
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "startTab"),
           let tab = AppTab(rawValue: raw) {
            return tab
        }
        #endif
        return .home
    }

    static var opensComposer: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openComposer")
        #else
        return false
        #endif
    }
}
