import XCTest

/// 영어 스모크 테스트 (다국어 1.1).
///
/// 1. 아이폰 언어를 영어(`-AppleLanguages (en)`)로 켜면 탭·홈·설정이 영어로 나온다.
/// 2. 설정 > 언어 / Language 에서 '한국어'를 고르면 앱을 다시 켜지 않아도 바로 한국어로 바뀐다.
/// 3. '시스템 따라가기'로 되돌리면 다시 영어가 된다 (다음 테스트를 위해 처음 상태로 정리).
///
/// 기록은 만들지 않는다. 단계별 화면은 `e1-en-…`·`e2-lang-…` 이름으로 UITEST_SCREENSHOT_DIR 에 남긴다.
final class EnglishLocaleUITests: XCTestCase {
    private var app: XCUIApplication!
    private var shotIndex = 0
    private let englishArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDownWithError() throws {
        // 실패해도 앱 언어를 '시스템 따라가기'로 돌려 둔다 (다른 테스트는 한국어 시스템에서 돈다)
        app.terminate()
        app.launchArguments = ["-appLanguage", "system"]
        app.launch()
        app.terminate()
    }

    func testEnglishLocaleSmoke() throws {
        app.launchArguments = englishArguments + ["-appLanguage", "system"]
        app.launch()

        // 1) 영어 시스템: 탭 4개와 홈 글자가 영어
        for title in ["Home", "Calendar", "Recap", "Settings"] {
            XCTAssertTrue(app.tabBars.buttons[title].waitForExistence(timeout: 20),
                          "영어 탭 '\(title)' 이 없어요. 탭: \(tabTitles())")
        }
        XCTAssertFalse(app.tabBars.buttons["홈"].exists, "영어인데 한국어 탭이 보여요")
        let count = element("home.todayCount")
        XCTAssertTrue(count.waitForExistence(timeout: 15), "홈 오늘 개수 카드가 없어요")
        XCTAssertTrue(count.label.hasPrefix("Today's cheers"), "홈 개수 문구가 영어가 아니에요: \(count.label)")
        XCTAssertFalse(containsHangul(count.label), "홈 개수 문구에 한글이 남았어요: \(count.label)")
        shot("en-home")

        tapTab("Calendar")
        shot("en-calendar")
        tapTab("Recap")
        shot("en-summary")

        tapTab("Settings")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 15), "설정 화면 제목이 영어가 아니에요")
        let picker = element("settings.language")
        XCTAssertTrue(picker.waitForExistence(timeout: 15), "언어 / Language 선택이 없어요")
        XCTAssertTrue(waitForLabel(containing: "System Default", in: picker, timeout: 15),
                      "언어 선택이 '시스템 따라가기(System Default)'가 아니에요: \(picker.label) / \(String(describing: picker.value))")
        shot("en-settings")

        // 2) 앱 안에서 한국어로 바꾸면 바로 한국어 탭이 된다
        choose(language: "한국어", in: picker)
        let switched = app.tabBars.buttons["홈"].waitForExistence(timeout: 20)
        if !switched { shot("lang-fail-after-ko") }
        XCTAssertTrue(switched,
                      "한국어를 골랐는데 탭이 바뀌지 않았어요. 탭: \(tabTitles())")
        XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 15),
                      "한국어를 고른 뒤 설정 화면에 남아 있지 않아요")
        shot("lang-settings-ko")
        tapTab("홈")
        XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 15))
        XCTAssertTrue(element("home.todayCount").label.hasPrefix("오늘의 뿌듯"),
                      "홈 문구가 한국어가 아니에요: \(element("home.todayCount").label)")
        shot("lang-home-ko")

        // 다시 켜도 고른 언어가 남는다
        app.terminate()
        app.launchArguments = englishArguments
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["홈"].waitForExistence(timeout: 20),
                      "다시 켜니 고른 언어(한국어)가 풀렸어요. 탭: \(tabTitles())")

        // 3) '시스템 따라가기'로 되돌리면 영어
        tapTab("설정")
        let pickerAgain = element("settings.language")
        XCTAssertTrue(pickerAgain.waitForExistence(timeout: 15))
        choose(language: "시스템 따라가기", in: pickerAgain)
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 20),
                      "시스템 따라가기로 돌렸는데 영어로 돌아오지 않았어요. 탭: \(tabTitles())")
        shot("lang-settings-en")
    }

    // MARK: - 도우미

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func containsHangul(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) }
    }

    private func tabTitles() -> String {
        app.tabBars.buttons.allElementsBoundByIndex.map(\.label).joined(separator: ", ")
    }

    private func tapTab(_ title: String) {
        let tab = app.tabBars.buttons[title]
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "탭 '\(title)' 이 없어요. 탭: \(tabTitles())")
        tab.tap()
        let deadline = Date().addingTimeInterval(15)
        while !tab.isSelected && Date() < deadline { usleep(300_000) }
    }

    private func waitForLabel(containing text: String, in element: XCUIElement, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if element.label.contains(text) || ((element.value as? String)?.contains(text) ?? false) { return true }
            usleep(300_000)
        } while Date() < deadline
        return false
    }

    /// 메뉴 모양 Picker: 누르면 선택지 버튼이 떠오른다
    private func choose(language title: String, in picker: XCUIElement) {
        picker.tap()
        let option = app.buttons[title].firstMatch
        if !option.waitForExistence(timeout: 15) {
            // 목록(내비게이션) 모양 Picker 로 그려진 경우
            let cell = app.cells.staticTexts[title].firstMatch
            XCTAssertTrue(cell.waitForExistence(timeout: 15), "언어 선택지 '\(title)' 가 나오지 않았어요")
            cell.tap()
            return
        }
        option.tap()
    }

    private func shot(_ name: String) {
        shotIndex += 1
        let fileName = String(format: "e%d-%@", shotIndex, name)
        let png = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)
        guard let dir = ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"], !dir.isEmpty else { return }
        let folder = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? png.write(to: folder.appendingPathComponent("\(fileName).png"))
    }
}
