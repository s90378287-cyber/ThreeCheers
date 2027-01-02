import Foundation

/// 화면 캡처용 실행 옵션 (DEBUG 빌드에서만 동작).
///
/// GitHub Actions 가 시뮬레이터에서 각 탭을 캡처할 때 실행 인자로 넘긴다.
///   예) 앱 실행 인자: -startTab calendar
///       앱 실행 인자: -openComposer YES   (홈에서 글 작성 시트를 바로 연다)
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

    /// 홈 "그때의 뿌듯" 규칙. 자동 사용 테스트가 기록 1개로도 카드를 확인할 수 있게
    /// `-pastPraiseMinimum 1 -pastPraiseIncludesToday YES` 로 조건을 낮춘다. (가짜 기록은 만들지 않음)
    static var pastPraiseRule: PastPraiseRule {
        #if DEBUG
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "pastPraiseMinimum") != nil {
            return PastPraiseRule(
                minimumEntries: max(1, defaults.integer(forKey: "pastPraiseMinimum")),
                includesToday: defaults.bool(forKey: "pastPraiseIncludesToday")
            )
        }
        #endif
        return .standard
    }

    /// 결산 화면 처음 기간 (캡처용) 예) -summaryPeriod year
    static var initialSummaryPeriod: SummaryPeriod {
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "summaryPeriod"),
           let period = SummaryPeriod(rawValue: raw) {
            return period
        }
        #endif
        return .week
    }

    /// DEBUG 꽃 그림 모음: 12종 꽃(0·1·2·3·5개), 정원, 분기·연간 꽃다발을 테마별 PNG 로 남긴다.
    /// 자동 사용 테스트만 `-renderFlowerGallery YES` 로 켠다. 그림용 예시 개수는 저장하지 않고 화면 기록에도 넣지 않는다.
    static var rendersFlowerGallery: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "renderFlowerGallery")
        #else
        return false
        #endif
    }

    /// 오늘 3칸 축하를 이미 봤다는 기록을 지운다. 자동 사용 테스트가 '하루 한 번 축하'를 처음부터 확인할 때
    /// `-resetCheerCelebration YES` 로 켠다. (기록은 건드리지 않는다)
    /// `-appLanguage system|ko|en`: 앱 언어(설정 > 언어 / Language)를 정하고 시작한다 (UI 테스트 정리용, DEBUG 전용)
    static func applyAppLanguageIfRequested() {
        #if DEBUG
        if let raw = UserDefaults.standard.string(forKey: "appLanguage"), let language = AppLanguage(rawValue: raw) {
            AppLanguage.selected = language
        }
        #endif
    }

    static func resetCheerCelebrationIfRequested() {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "resetCheerCelebration") {
            UserDefaults.standard.removeObject(forKey: DailyCheerGoal.celebratedDayKey)
        }
        #endif
    }

    /// 앱 잠금 화면을 띄운 채로 시작한다 (캡처·UI 테스트용, 자동으로 열지 않는다) 예) -appLockPreview YES
    /// 설정의 '앱 잠금' 값은 바꾸지 않는다.
    static var showsAppLockPreview: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "appLockPreview")
        #else
        return false
        #endif
    }

    /// 홈이 처음 뜰 때 글 작성 시트를 바로 연다 (캡처용) 예) -openComposer YES
    static var opensComposer: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openComposer")
        #else
        return false
        #endif
    }
}
