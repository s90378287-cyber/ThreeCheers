import CoreText
import Foundation
import UIKit

/// 앱에 함께 넣은 둥근 고딕(나눔스퀘어라운드)을 실행할 때 등록한다.
///
/// - Swift Playgrounds·Xcode 에서 여는 앱 패키지(`ThreeCheers.swiftpm`)에서는 SwiftPM 리소스
///   (`Bundle.module`)에서 폰트 파일을 찾는다.
/// - CI 가 XcodeGen 으로 만드는 Xcode 프로젝트에서는 앱 번들(`Bundle.main`) 리소스에서 찾는다.
/// - 폰트를 찾지 못하거나 이미 등록된 경우에도 앱은 시스템 폰트로 그려지며 실행된다.
///   (제목이 실제로 둥근 고딕으로 바뀌었는지는 CI 스크린샷으로 확인한다 — `docs/VERIFICATION.md`)
enum TCFontLoader {
    /// 앱에 넣은 폰트 파일 이름 (확장자 제외)
    private static let bundledFontFileNames = ["NanumSquareRoundEB", "NanumSquareRoundB"]

    /// 앱 시작 시 한 번 호출한다. 같은 폰트를 다시 등록해도 문제되지 않는다.
    static func registerBundledFonts() {
        for url in bundledFontURLs() {
            _ = CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }

        #if DEBUG
        // CI 로그에서 폰트가 실제로 등록됐는지 확인할 수 있게 남긴다.
        for name in [TCFont.Name.roundedExtraBold, TCFont.Name.roundedBold] {
            print("[font] \(name) \(isAvailable(name) ? "registered" : "NOT available")")
        }
        #endif
    }

    /// PostScript 이름으로 폰트를 실제로 쓸 수 있는지 확인한다.
    static func isAvailable(_ postScriptName: String) -> Bool {
        UIFont(name: postScriptName, size: 12) != nil
    }

    /// 앱 번들 안에서 찾은 폰트 파일 위치
    private static func bundledFontURLs() -> [URL] {
        bundledFontFileNames.compactMap { name in
            #if SWIFT_PACKAGE
            if let url = Bundle.module.url(forResource: name, withExtension: "ttf") {
                return url
            }
            #endif
            return Bundle.main.url(forResource: name, withExtension: "ttf")
        }
    }
}
