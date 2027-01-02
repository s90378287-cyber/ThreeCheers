import Foundation
import LocalAuthentication
import Observation

/// 앱 잠금 (설정 > 보안 > 앱 잠금). Face ID · Touch ID · 아이폰 암호(`.deviceOwnerAuthentication`)로 연다.
///
/// - 켜 둔 값은 기기 `UserDefaults.standard` 의 `ppudut.appLock.enabled` (기본 false). 위젯과 함께 쓰지 않는다.
/// - 켜져 있으면 잠긴 채로 시작하고, 앱이 `.background` 로 가면 다시 잠근다 (`.inactive` 에서는 잠그지 않는다 —
///   시트·Face ID 확인 창만으로도 `.inactive` 가 되기 때문).
/// - 앱이 `.active` 로 돌아오면 잠겨 있을 때 한 번 자동으로 확인 창을 띄운다. 취소·실패하면 다시 백그라운드에
///   갈 때까지 자동으로 묻지 않고, 잠금 화면의 버튼으로만 연다.
/// - 인증 결과를 반영하는 부분(`finishEnable`·`finishUnlock`·`lockIfNeeded`·`disable`)은 순수 로직이라
///   DEBUG 자체 점검이 가짜 결과로 확인한다.
@Observable
final class AppLockManager {
    static let shared = AppLockManager()

    static let enabledKey = "ppudut.appLock.enabled"

    /// 설정에서 켰는지
    private(set) var isEnabled: Bool
    /// 지금 잠금 화면으로 덮여 있어야 하는지
    private(set) var isLocked: Bool
    /// 잠금 화면·설정에 보여 줄 안내 (실패·사용 불가)
    var message: String?
    /// 확인 창이 떠 있는 동안 true (두 번 띄우지 않는다)
    private(set) var isAuthenticating = false

    /// 취소·실패 뒤에는 다시 백그라운드에 갈 때까지 자동으로 묻지 않는다
    @ObservationIgnored private var autoUnlockSuppressed = false
    /// 캡처·UI 테스트용 잠금 화면 미리보기 (`-appLockPreview YES`): 자동으로 열지 않는다
    @ObservationIgnored let isPreview: Bool
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let authenticator: AppLockAuthenticator

    init(defaults: UserDefaults = .standard,
         authenticator: AppLockAuthenticator = .system,
         preview: Bool = LaunchOptions.showsAppLockPreview) {
        self.defaults = defaults
        self.authenticator = authenticator
        self.isPreview = preview
        let enabled = defaults.bool(forKey: Self.enabledKey)
        isEnabled = enabled
        // 켜져 있으면 잠긴 채로 시작한다
        isLocked = enabled || preview
    }

    /// 이 기기에서 잠금을 여는 방법 (버튼 문구에 쓴다)
    var method: AppLockMethod { authenticator.method() }

    // MARK: - 순수 상태 변화 (자체 점검 대상)

    /// 백그라운드로 갈 때: 켜져 있으면 잠근다
    func lockIfNeeded() {
        guard isEnabled || isPreview else { return }
        isLocked = true
        autoUnlockSuppressed = false
    }

    func disable() {
        isEnabled = false
        isLocked = false
        message = nil
        defaults.set(false, forKey: Self.enabledKey)
    }

    /// 켜기 확인 결과 반영. 성공할 때만 켠다.
    func finishEnable(_ result: AppLockAuthResult) {
        switch result {
        case .success:
            isEnabled = true
            isLocked = false
            message = nil
            defaults.set(true, forKey: Self.enabledKey)
        case .cancelled:
            message = nil
        case .failed(let reason), .unavailable(let reason):
            message = reason
        }
    }

    /// 열기 확인 결과 반영. 성공하면 연다. 실패·취소면 잠긴 채로 두고 자동 재시도를 멈춘다.
    func finishUnlock(_ result: AppLockAuthResult) {
        switch result {
        case .success:
            isLocked = false
            message = nil
        case .cancelled:
            autoUnlockSuppressed = true
            message = nil
        case .failed(let reason), .unavailable(let reason):
            autoUnlockSuppressed = true
            message = reason
        }
    }

    // MARK: - 인증

    /// 설정에서 켤 때. 기기에 Face ID·암호가 없으면 안내만 남기고 켜지 않는다.
    @MainActor
    func enable() async {
        guard !isAuthenticating else { return }
        if let problem = authenticator.unavailableReason() {
            finishEnable(.unavailable(problem))
            return
        }
        isAuthenticating = true
        let reason = String(localized: "앱 잠금을 켜려면 Face ID로 확인해 주세요", bundle: .l10n, locale: L10n.locale)
        let result = await authenticator.authenticate(reason)
        isAuthenticating = false
        finishEnable(result)
    }

    /// 잠금 화면의 '열기' 버튼
    @MainActor
    func unlock() async {
        guard isLocked, !isAuthenticating else { return }
        if let problem = authenticator.unavailableReason() {
            // 켠 뒤에 아이폰 암호를 꺼 버렸다면 잠글 방법이 없으므로 연다 (기록을 못 보게 가두지 않는다)
            if isEnabled && !isPreview {
                isLocked = false
                message = nil
            } else {
                finishUnlock(.unavailable(problem))
            }
            return
        }
        isAuthenticating = true
        let reason = String(localized: "뿌듯을 열려면 확인해 주세요", bundle: .l10n, locale: L10n.locale)
        let result = await authenticator.authenticate(reason)
        isAuthenticating = false
        finishUnlock(result)
    }

    /// 앱이 앞으로 나왔을 때 한 번만 자동으로 묻는다 (미리보기·취소 뒤에는 묻지 않는다)
    @MainActor
    func unlockAutomaticallyIfNeeded() async {
        guard isLocked, !isPreview, !autoUnlockSuppressed, !isAuthenticating else { return }
        await unlock()
    }
}

/// 잠금을 여는 방법
enum AppLockMethod: Equatable {
    case faceID
    case touchID
    case opticID
    case passcode

    /// 잠금 화면 버튼 문구
    var unlockTitle: String {
        switch self {
        case .faceID: return String(localized: "Face ID로 열기", bundle: .l10n, locale: L10n.locale)
        case .touchID: return String(localized: "Touch ID로 열기", bundle: .l10n, locale: L10n.locale)
        case .opticID: return String(localized: "Optic ID로 열기", bundle: .l10n, locale: L10n.locale)
        case .passcode: return String(localized: "아이폰 암호로 열기", bundle: .l10n, locale: L10n.locale)
        }
    }

    /// 잠금 화면 안내 문구
    var prompt: String {
        switch self {
        case .faceID: return String(localized: "Face ID로 열어 주세요", bundle: .l10n, locale: L10n.locale)
        case .touchID: return String(localized: "Touch ID로 열어 주세요", bundle: .l10n, locale: L10n.locale)
        case .opticID: return String(localized: "Optic ID로 열어 주세요", bundle: .l10n, locale: L10n.locale)
        case .passcode: return String(localized: "아이폰 암호로 열어 주세요", bundle: .l10n, locale: L10n.locale)
        }
    }

    var systemImage: String {
        switch self {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .passcode: return "lock.fill"
        }
    }
}

/// 확인 결과
enum AppLockAuthResult: Equatable {
    case success
    case cancelled
    case failed(String)
    case unavailable(String)
}

/// 실제 확인 창(LocalAuthentication). 자체 점검에서는 가짜로 바꿔 끼운다.
struct AppLockAuthenticator {
    /// 쓸 수 없으면 안내 문구, 쓸 수 있으면 nil
    var unavailableReason: () -> String?
    var method: () -> AppLockMethod
    var authenticate: (_ reason: String) async -> AppLockAuthResult

    static var system: AppLockAuthenticator {
        AppLockAuthenticator(
            unavailableReason: {
                let context = LAContext()
                var error: NSError?
                guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
                    return String(localized: "아이폰에 암호가 설정되어 있지 않아 앱 잠금을 쓸 수 없어요. 아이폰 설정에서 암호를 먼저 켜 주세요.", bundle: .l10n, locale: L10n.locale)
                }
                // Face ID 는 Info.plist 의 사용 목적 문구가 있어야 쓸 수 있다 (없는 빌드에서 묻지 않는다)
                _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
                if context.biometryType == .faceID,
                   Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription") == nil {
                    return String(localized: "이 빌드에서는 Face ID를 쓸 수 없어요.", bundle: .l10n, locale: L10n.locale)
                }
                return nil
            },
            method: {
                let context = LAContext()
                guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return .passcode }
                switch context.biometryType {
                case .faceID: return .faceID
                case .touchID: return .touchID
                case .opticID: return .opticID
                case .none: return .passcode
                @unknown default: return .passcode
                }
            },
            authenticate: { reason in
                let context = LAContext()
                do {
                    let ok = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
                    return ok ? .success : .failed(String(localized: "확인하지 못했어요. 다시 시도해 주세요.", bundle: .l10n, locale: L10n.locale))
                } catch let error as LAError {
                    switch error.code {
                    case .userCancel, .appCancel, .systemCancel, .userFallback:
                        return .cancelled
                    case .passcodeNotSet, .biometryNotEnrolled, .biometryNotAvailable:
                        return .unavailable(String(localized: "아이폰에 암호가 설정되어 있지 않아 앱 잠금을 쓸 수 없어요. 아이폰 설정에서 암호를 먼저 켜 주세요.", bundle: .l10n, locale: L10n.locale))
                    default:
                        return .failed(String(localized: "확인하지 못했어요. 다시 시도해 주세요.", bundle: .l10n, locale: L10n.locale))
                    }
                } catch {
                    return .failed(String(localized: "확인하지 못했어요. 다시 시도해 주세요.", bundle: .l10n, locale: L10n.locale))
                }
            }
        )
    }
}
