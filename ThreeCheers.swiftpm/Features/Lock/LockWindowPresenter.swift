import Observation
import SwiftUI
import UIKit

/// 잠금 화면을 앱 맨 위의 따로 만든 창(UIWindow, `.alert` 보다 높은 층)에 띄운다.
///
/// 탭 화면 위에 그리기만 하면 열려 있던 시트(글 작성 등)가 잠금 화면 위로 올라오므로, 창을 하나 더 만들어 모두 덮는다.
/// 창을 만들지 못하면(`isShowing == false`) `ThreeCheersApp` 이 탭 화면 위에 잠금 화면을 직접 그린다.
@Observable
final class LockWindowPresenter {
    static let shared = LockWindowPresenter()

    /// 맨 위 창에 잠금 화면이 떠 있는지
    private(set) var isShowing = false

    @ObservationIgnored private var window: UIWindow?

    @MainActor
    func update(locked: Bool) {
        if locked { show() } else { hide() }
    }

    @MainActor
    private func show() {
        guard window == nil else { return }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive })
            ?? scenes.first(where: { $0.activationState == .foregroundInactive })
            ?? scenes.first
        else { return }

        let host = UIHostingController(
            rootView: LockScreenView()
                .environment(\.locale, L10n.locale)
                .preferredColorScheme(.light)
        )
        let window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.windowLevel = .alert + 1
        window.accessibilityViewIsModal = true
        window.makeKeyAndVisible()
        self.window = window
        isShowing = true
    }

    @MainActor
    private func hide() {
        guard let window else { return }
        window.isHidden = true
        let scene = window.windowScene
        self.window = nil
        isShowing = false
        // 원래 앱 창을 다시 키 창으로
        scene?.windows.first(where: { !$0.isHidden && $0.windowLevel == .normal })?.makeKey()
    }
}
