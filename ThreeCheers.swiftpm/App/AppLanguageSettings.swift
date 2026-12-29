import Foundation
import Observation
import WidgetKit

/// 설정 > 언어 / Language 선택을 화면에 알리는 매니저 (앱 전용, `ThemeManager` 와 같은 방식).
///
/// 고른 값은 `AppLanguage.selected`(App Group UserDefaults)에 먼저 저장한 뒤 `selected` 를 바꾼다.
/// `ThreeCheersApp` 이 `selected` 로 화면을 새로 만들어(`.id`) 코드에서 만든 글자까지 새 언어로 다시 그린다.
@Observable
final class AppLanguageSettings {
    static let shared = AppLanguageSettings()

    /// 지금 고른 앱 언어
    private(set) var selected: AppLanguage

    private init() {
        selected = AppLanguage.selected
    }

    /// 언어를 고르고 저장한다. 홈 화면 위젯도 바로 새 언어로 다시 그리게 한다
    /// (위젯은 App Group 의 같은 설정을 읽는다. 요약 글자는 `ThreeCheersApp` 이 새 언어로 다시 남긴다).
    func select(_ language: AppLanguage) {
        guard language != selected else { return }
        AppLanguage.selected = language
        selected = language
        WidgetCenter.shared.reloadAllTimelines()
    }
}
