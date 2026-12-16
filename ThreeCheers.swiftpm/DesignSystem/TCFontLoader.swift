import CoreText
import Foundation
import UIKit

/// 앱에 함께 넣은 둥근 고딕(나눔스퀘어라운드)을 실행할 때 등록한다.
///
/// - 폰트 파일은 앱 번들(또는 SwiftPM 리소스 번들) 안에 함께 복사된다. 빌드 방식마다 위치가
///   달라서 앱 번들 → 코드가 들어 있는 번들 → 앱 안의 `.bundle` 순서로 찾는다.
/// - 폰트를 찾지 못하거나 이미 등록된 경우에도 앱은 시스템 제목 폰트로 그려지며 실행된다.
///   (제목이 실제로 둥근 고딕으로 그려졌는지는 `docs/VERIFICATION.md` 의 CI 스크린샷으로 확인한다)
enum TCFontLoader {
    /// 앱에 넣은 폰트 파일 이름 (확장자 제외)
    private static let bundledFontFileNames = ["NanumSquareRoundEB", "NanumSquareRoundB"]

    /// 번들을 찾기 위한 표식용 타입
    private final class BundleMarker {}

    /// 앱 시작 시 한 번 호출한다. 같은 폰트를 다시 등록해도 문제되지 않는다.
    @discardableResult
    static func registerBundledFonts() -> [String] {
        let urls = bundledFontURLs()
        for url in urls {
            _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }

        #if DEBUG
        // CI 로그에서 폰트가 실제로 등록됐는지 확인할 수 있게 남긴다.
        print("[font] files found: \(urls.count)")
        for name in [TCFont.Name.roundedExtraBold, TCFont.Name.roundedBold] {
            print("[font] \(name) \(isAvailable(name) ? "registered" : "NOT available")")
        }
        #endif

        return urls.map(\.lastPathComponent)
    }

    /// PostScript 이름으로 폰트를 실제로 쓸 수 있는지 확인한다.
    static func isAvailable(_ postScriptName: String) -> Bool {
        UIFont(name: postScriptName, size: 12) != nil
    }

    /// 앱 번들 안에서 찾은 폰트 파일 위치
    private static func bundledFontURLs() -> [URL] {
        let bundles = candidateBundles()
        return bundledFontFileNames.compactMap { name in
            for bundle in bundles {
                if let url = bundle.url(forResource: name, withExtension: "ttf") {
                    return url
                }
            }
            return nil
        }
    }

    /// 폰트가 들어 있을 만한 번들 목록 (앱 번들, 코드 번들, 앱 안의 리소스 번들)
    private static func candidateBundles() -> [Bundle] {
        var bundles: [Bundle] = [Bundle.main, Bundle(for: BundleMarker.self)]

        // SwiftPM 이 리소스를 별도 번들(`*.bundle`)로 넣는 빌드 방식도 있다.
        let nested = Bundle.main.urls(forResourcesWithExtension: "bundle", subdirectory: nil) ?? []
        bundles.append(contentsOf: nested.compactMap { Bundle(url: $0) })

        return bundles
    }
}
