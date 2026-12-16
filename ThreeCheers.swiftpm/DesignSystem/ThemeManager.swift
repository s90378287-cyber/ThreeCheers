import Foundation
import Observation

/// 테마 선택을 기기에 저장하고 화면에 알리는 매니저.
///
/// 설정 화면에서 고른 테마는 `ppudut.theme` 키에 저장되어 앱을 다시 켜도 유지된다.
/// `TCColor` 토큰이 이 매니저의 팔레트를 읽기 때문에, `selected` 가 바뀌면
/// 테마 색을 쓰는 모든 화면이 바로 다시 그려진다.
@Observable
final class ThemeManager {
    static let shared = ThemeManager()

    /// UserDefaults 저장 키
    static let storageKey = "ppudut.theme"

    /// 지금 고른 테마.
    private(set) var selected: AppTheme

    /// 현재 테마의 색 모음.
    var palette: TCThemePalette { selected.palette }

    private init() {
        var initial = AppTheme.lilac
        if let stored = UserDefaults.standard.string(forKey: Self.storageKey),
           let saved = AppTheme(rawValue: stored) {
            initial = saved
        }
        #if DEBUG
        // 캡처·테스트용 실행 인자: -startTheme pink (저장된 선택은 바꾸지 않는다)
        if let raw = UserDefaults.standard.string(forKey: "startTheme"),
           let preview = AppTheme(rawValue: raw) {
            initial = preview
        }
        #endif
        selected = initial
    }

    /// 저장하지 않고 이번 실행에서만 테마를 바꾼다.
    /// 홈 화면 위젯(앱이 남긴 테마로 그리기)과 DEBUG 꽃 그림 모음처럼 사용자의 선택을 바꾸면 안 되는 곳에서 쓴다.
    func apply(_ theme: AppTheme) {
        guard theme != selected else { return }
        selected = theme
    }

    /// 테마를 고르고 기기에 저장한다.
    func select(_ theme: AppTheme) {
        guard theme != selected else { return }
        selected = theme
        UserDefaults.standard.set(theme.rawValue, forKey: Self.storageKey)
    }
}
