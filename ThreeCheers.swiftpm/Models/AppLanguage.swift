import Foundation

/// 앱 언어 (설정 > 언어 / Language): 시스템 따라가기 · 한국어 · English.
///
/// - 고른 값은 App Group `UserDefaults` 에 저장해 홈 화면 위젯도 같은 언어로 그린다.
///   (App Group 을 쓸 수 없는 빌드에서는 앱 기본 `UserDefaults`)
/// - 화면 글자는 `Resources/Localizable.xcstrings`(원문 한국어, 영어 번역)에서 찾는다.
///   SwiftUI 글자(`Text("…")`·`Button("…")` 등)는 루트의 `.environment(\.locale, L10n.locale)` 로,
///   코드에서 만드는 글자는 `String(localized: "…", bundle: .l10n, locale: L10n.locale)` 로 고른 언어를 따른다.
/// - 앱 이름·권한 안내(InfoPlist.xcstrings)와 위젯 갤러리 이름은 iOS 가 정하므로 아이폰 언어(또는
///   iOS 설정 > 뿌듯 > 언어)를 따른다.
/// - 이 파일은 위젯 확장도 함께 컴파일한다 (앱 전용 타입을 쓰지 않는다).
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case ko
    case en

    var id: String { rawValue }

    /// 저장 키 (App Group)
    static let storageKey = "ppudut.appLanguage"

    /// 한 번만 만든다 (글자·날짜를 그릴 때마다 불리므로 매번 새로 만들면 화면이 느려진다)
    static let defaults: UserDefaults = UserDefaults(suiteName: WidgetSnapshot.appGroupID) ?? .standard

    /// 지금 고른 언어 (처음에는 시스템 따라가기)
    static var selected: AppLanguage {
        get { AppLanguage(rawValue: defaults.string(forKey: storageKey) ?? "") ?? .system }
        set { defaults.set(newValue.rawValue, forKey: storageKey) }
    }

    /// 실제로 쓰는 언어 코드 ("ko" 또는 "en")
    var resolvedCode: String {
        switch self {
        case .ko: return "ko"
        case .en: return "en"
        case .system: return Self.systemCode
        }
    }

    /// iOS 가 이 앱에 고른 언어 (아이폰 언어 또는 iOS 설정의 앱별 언어). 지원하지 않는 언어면 한국어.
    /// 아이폰 언어를 바꾸면 iOS 가 앱을 새로 띄우므로 실행 동안 한 번만 계산한다.
    static let systemCode: String = {
        let preferred = Bundle.main.preferredLocalizations.first ?? "ko"
        return preferred.hasPrefix("en") ? "en" : "ko"
    }()

    /// 설정 화면에 보이는 이름. 언어 이름은 그 언어 그대로 쓴다 (한국어 · English).
    var title: String {
        switch self {
        case .system: return String(localized: "시스템 따라가기", bundle: .l10n, locale: L10n.locale)
        case .ko: return "한국어"
        case .en: return "English"
        }
    }
}

/// 고른 앱 언어에 맞춘 번역 묶음·로캘·음성 인식 로캘.
enum L10n {
    /// 지금 화면 언어 코드 ("ko" / "en")
    static var code: String { AppLanguage.selected.resolvedCode }

    static var isKorean: Bool { code == "ko" }

    /// 날짜·숫자 표시와 SwiftUI 글자 찾기에 쓰는 로캘.
    /// 아이폰 언어와 같은 언어면 아이폰 로캘(지역 형식 포함), 다르면 ko_KR / en_US.
    static var locale: Locale { locales[code] ?? Locale(identifier: "ko_KR") }

    private static let locales: [String: Locale] = {
        var result: [String: Locale] = [:]
        for code in ["ko", "en"] {
            let current = Locale.current
            result[code] = current.language.languageCode?.identifier == code
                ? current
                : Locale(identifier: code == "ko" ? "ko_KR" : "en_US")
        }
        return result
    }()

    /// 음성 받아쓰기 로캘 (SFSpeechRecognizer)
    static var speechLocaleIdentifier: String { isKorean ? "ko-KR" : "en-US" }

    /// `String(localized:bundle:)` 에 넘기는 번역 묶음.
    /// iOS 가 고른 언어와 같으면 앱 번들 그대로, 앱 안에서 다른 언어를 고르면 그 언어의 .lproj 묶음.
    static var bundle: Bundle {
        let code = code
        if code == AppLanguage.systemCode { return .main }
        return languageBundles[code] ?? .main
    }

    /// 언어별 .lproj 묶음 (Localizable.xcstrings 를 빌드하면 ko.lproj · en.lproj 가 생긴다)
    private static let languageBundles: [String: Bundle] = {
        var bundles: [String: Bundle] = [:]
        for code in ["ko", "en"] {
            if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                bundles[code] = bundle
            }
        }
        return bundles
    }()

    /// 데이터로 정해지는 키(기본 칩 문구 등)를 지금 언어로 찾는다. 카탈로그에 없으면 키 그대로.
    static func lookup(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: nil)
    }

    /// 키를 지원하는 모든 언어로 찾은 값 (언어를 바꾸기 전에 저장된 기본 문구를 알아보는 데 쓴다)
    static func allTranslations(of key: String) -> Set<String> {
        var values: Set<String> = [key]
        for bundle in languageBundles.values {
            values.insert(bundle.localizedString(forKey: key, value: key, table: nil))
        }
        return values
    }
}

extension Bundle {
    /// 고른 앱 언어의 번역 묶음 — `String(localized: "…", bundle: .l10n, locale: L10n.locale)`
    static var l10n: Bundle { L10n.bundle }
}
