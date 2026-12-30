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
        tolerating("정리 전 앱 종료", Self.launchFailureKeywords) { app.terminate() }
        app.launchArguments = ["-appLanguage", "system"]
        launchApp()
        tolerating("정리 뒤 앱 종료", Self.launchFailureKeywords) { app.terminate() }
    }

    func testEnglishLocaleSmoke() throws {
        app.launchArguments = englishArguments + ["-appLanguage", "system"]
        launchApp()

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
        launchApp()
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

    /// 아이폰은 한국어(CI 시뮬레이터 기본)인데 앱 안에서 English 를 고른 경우 (1.1 영문 모드 미번역 4곳).
    /// 한국어로 기본 칩 '물 한 잔 마심'을 남긴 뒤 영어로 켜서 확인한다:
    /// 홈 작성 도움 질문 3줄 · 기록 목록·3칸의 기본 칩 문구 · 캘린더 요일 머리글 · 결산 Top 3 (Day by Day 축은 캡처로 확인)
    func testInAppEnglishOnKoreanSystem() throws {
        // 중간에 실패해도 이 테스트가 남긴 기록을 치운다 (다음 회차·다음 테스트 개수가 어긋나지 않게)
        addTeardownBlock { [weak self] in self?.cleanUpAddedRecords() }
        app.launchArguments = ["-appLanguage", "ko"]
        launchApp()
        let count = element("home.todayCount")
        XCTAssertTrue(count.waitForExistence(timeout: 20), "홈 오늘 개수 카드가 없어요")
        let before = Int(count.label.filter(\.isNumber)) ?? 0
        baselineCount = before
        let water = element("quickChip.water")
        XCTAssertTrue(water.waitForExistence(timeout: 15), "기본 칩 '물 한 잔 마심'이 없어요")
        water.tap()
        addedRecords += 1
        XCTAssertTrue(waitForCount(before + 1, timeout: 15), "칩을 눌렀는데 오늘 개수가 늘지 않았어요: \(count.label)")

        // 앱 안에서 English (아이폰 언어는 그대로 한국어)
        app.terminate()
        app.launchArguments = ["-appLanguage", "en"]
        launchApp()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 20), "English 를 골랐는데 탭이 영어가 아니에요. 탭: \(tabTitles())")

        // 1) 작성 도움 카드 질문 3줄
        let hint = element("home.promptHint")
        XCTAssertTrue(hint.waitForExistence(timeout: 15), "작성 도움 카드가 없어요")
        for phrase in ["When Nothing Comes to Mind", "without putting it off", "kind to someone", "making it through"] {
            XCTAssertTrue(hint.label.contains(phrase), "작성 도움 카드에 '\(phrase)'가 없어요: \(hint.label)")
        }
        XCTAssertFalse(containsHangul(hint.label), "작성 도움 카드에 한글이 남았어요: \(hint.label)")

        // 4) 한국어로 남긴 기본 칩 기록이 영어로 보인다 (저장된 문구는 그대로, 보여 줄 때만 바꾼다)
        let englishRow = row(containing: "Drank water")
        XCTAssertTrue(englishRow.waitForExistence(timeout: 15), "한국어로 남긴 기본 칩 기록이 영어로 보이지 않아요")
        XCTAssertFalse(row(containing: "물 한 잔 마심").exists, "기록 목록에 기본 칩 한국어 문구가 남았어요")
        shot("en-in-app-home")

        // 2) 캘린더 요일 머리글
        tapTab("Calendar")
        let weekdays = app.descendants(matching: .any).matching(identifier: "calendar.weekday")
        XCTAssertTrue(weekdays.firstMatch.waitForExistence(timeout: 15), "캘린더 요일 머리글이 없어요")
        let headers = weekdays.allElementsBoundByIndex.map(\.label)
        XCTAssertEqual(headers.count, 7, "요일 머리글이 7개가 아니에요: \(headers)")
        XCTAssertFalse(headers.contains { containsHangul($0) }, "캘린더 요일 머리글이 한국어예요: \(headers)")
        XCTAssertTrue(headers.contains("Mon"), "캘린더 요일 머리글에 Mon 이 없어요: \(headers)")
        // 영어 복수형은 아이폰 언어(한국어)가 아니라 앱 언어 규칙으로 ("1 days"·"1 cheers" 가 아니게)
        let monthSummary = element("calendar.monthSummary")
        XCTAssertTrue(monthSummary.waitForExistence(timeout: 15), "이번 달 요약이 없어요")
        XCTAssertNil(monthSummary.label.range(of: #"\b1 (days|cheers)\b"#, options: .regularExpression),
                     "영어 복수형이 한국어 규칙으로 나왔어요: \(monthSummary.label)")
        shot("en-in-app-calendar")

        // 3)·4) 결산: Day by Day(주간 그래프 축은 캡처) · Top 3 에 기본 칩이 영어로
        tapTab("Recap")
        let rankingRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "summary.ranking.row", "Drank water")).firstMatch
        var swipes = 0
        while !rankingRow.exists && swipes < 6 { app.swipeUp(); swipes += 1 }
        XCTAssertTrue(rankingRow.waitForExistence(timeout: 15), "Top 3 에 기본 칩이 영어로 보이지 않아요")
        XCTAssertFalse(containsHangul(rankingRow.label), "Top 3 줄에 한글이 남았어요: \(rankingRow.label)")
        // Day by Day 주간 그래프 x축 요일 (캡처로 확인)
        // 그래프 카드는 Top 3 아래에 있어요. 카드 전체가 화면 안에 들어올 때까지 조금씩 끌어요.
        let trend = element("summary.trend")
        XCTAssertTrue(trend.waitForExistence(timeout: 15), "Day by Day 카드가 없어요")
        let screen = app.windows.firstMatch.frame
        let visible = screen.insetBy(dx: 0, dy: 60)
        swipes = 0
        while !visible.contains(trend.frame) && swipes < 10 {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let delta = trend.frame.midY - screen.midY
            let step = max(-screen.height * 0.3, min(screen.height * 0.3, -delta))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: step)))
            usleep(800_000)
            swipes += 1
        }
        XCTAssertTrue(visible.contains(trend.frame), "Day by Day 카드를 화면에 다 보이게 하지 못했어요: \(trend.frame)")
        shot("en-in-app-daybyday")
        app.swipeDown(); app.swipeDown(); app.swipeDown()
        shot("en-in-app-summary")

        // 정리: 테스트로 남긴 기록 지우기 (영어 메뉴 'Delete')
        tapTab("Home")
        scrollToTop()
        deleteRow(containing: "Drank water", menuTitle: "Delete")
        XCTAssertTrue(waitForCount(before, timeout: 15), "테스트 기록을 지우지 못했어요: \(element("home.todayCount").label)")
    }

    // MARK: - 도우미

    /// 홈 '오늘의 뿌듯 N개' 숫자가 n 이 될 때까지 (최소 15초)
    private func waitForCount(_ n: Int, timeout: TimeInterval) -> Bool {
        let count = element("home.todayCount")
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if count.exists, Int(count.label.filter(\.isNumber)) == n { return true }
            usleep(300_000)
        } while Date() < deadline
        return false
    }

    private func row(containing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "praise.row", text))
            .firstMatch
    }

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

    // MARK: - 느린 러너 대비 (PraiseFlowUITests 와 같은 방식)

    /// 이 테스트가 남긴 기록 수와 남기기 전 홈 '오늘의 뿌듯' 개수. 지우면 addedRecords 를 줄인다.
    private var addedRecords = 0
    private var baselineCount = 0

    /// 기록 한 줄을 길게 눌러 메뉴의 menuTitle('삭제'·'Delete')로 지운다.
    /// 줄을 화면 가운데로 옮긴 뒤 누르고, 메뉴는 15초 기다린다. 메뉴가 안 뜨거나
    /// "Timed out while evaluating UI query" 가 나면 메뉴를 닫고 한 번 더 길게 누른다.
    @discardableResult
    private func deleteRow(containing text: String, menuTitle: String, required: Bool = true,
                           file: StaticString = #filePath, line: UInt = #line) -> Bool {
        let rows = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "praise.row", text))
        let target = scrollToRow(containing: text)
        guard target.waitForExistence(timeout: 15) else {
            if required { XCTFail("지울 기록이 없어요: \(text)", file: file, line: line) }
            return false
        }
        let countBefore = rows.count
        for attempt in 1...2 {
            if attempt > 1 {
                if rows.count < countBefore { return markDeleted() }
                _ = scrollToRow(containing: text)
            }
            if !ensureVisible(target) {
                print("[UI test] 지울 줄이 화면 안에 다 들어오지 않았어요 (\(attempt)번째): \(text) \(target.frame)")
            }
            var menuItem: XCUIElement?
            tolerating("길게 누른 뒤 메뉴 대기 중 UI 질의 시간 초과", Self.uiQueryTimeoutKeywords) {
                target.press(forDuration: 1.2)
                menuItem = waitForMenuItem(menuTitle, timeout: 15)
            }
            if let item = menuItem {
                tolerating("삭제 누르기 중 UI 질의 시간 초과", Self.uiQueryTimeoutKeywords) { item.tap() }
                if waitUntil(timeout: 15, { rows.count < countBefore }) { return markDeleted() }
                print("[UI test] '\(menuTitle)'를 눌렀는데 줄 수가 그대로예요 (\(attempt)번째): \(text)")
            } else {
                print("[UI test] 길게 눌러도 '\(menuTitle)' 메뉴를 찾지 못했어요 (\(attempt)번째): \(text)")
                shot("delete-menu-missing-\(attempt)")
            }
            dismissContextMenuIfOpen()
        }
        if rows.count < countBefore { return markDeleted() }
        if required { XCTFail("\(menuTitle) 메뉴가 나오지 않았어요 (2번 길게 누름): \(text)", file: file, line: line) }
        return false
    }

    private func markDeleted() -> Bool {
        addedRecords = max(0, addedRecords - 1)
        return true
    }

    /// 길게 누른 메뉴의 항목. button 또는 menuItem 으로 보일 수 있어 둘 다 찾는다.
    private func waitForMenuItem(_ title: String, timeout: TimeInterval) -> XCUIElement? {
        let candidates = [app.buttons[title].firstMatch, app.menuItems[title].firstMatch]
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if let found = candidates.first(where: { $0.exists }) { return found }
            usleep(300_000)
        } while Date() < deadline
        return nil
    }

    /// 열려 있을 수 있는 길게 누른 메뉴를 닫는다 (맨 위 상태 막대 자리를 누른다).
    private func dismissContextMenuIfOpen() {
        tolerating("메뉴 닫기 중 UI 질의 시간 초과", Self.uiQueryTimeoutKeywords) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)).tap()
        }
        usleep(800_000)
    }

    /// 줄이 화면 위 머리말·아래 탭 막대에 가리지 않게 화면 가운데 쪽으로 조금씩 끌어 옮긴다.
    @discardableResult
    private func ensureVisible(_ target: XCUIElement) -> Bool {
        let window = app.windows.firstMatch.frame
        guard window.height > 0 else { return target.isHittable }
        let safe = CGRect(x: window.minX, y: window.minY + 100, width: window.width, height: window.height - 100 - 140)
        for _ in 0..<4 {
            let frame = target.frame
            if safe.contains(CGPoint(x: frame.midX, y: frame.midY)) && target.isHittable { return true }
            let step = max(-window.height * 0.3, min(window.height * 0.3, safe.midY - frame.midY))
            // 아주 짧게 끌면 탭으로 읽혀 칩을 누를 수 있다 → 짧은 이동은 하지 않는다
            guard abs(step) >= 60 else { break }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: step)))
            usleep(600_000)
        }
        let frame = target.frame
        return safe.contains(CGPoint(x: frame.midX, y: frame.midY)) && target.isHittable
    }

    /// 기록 목록은 홈 아래쪽에 있다 → 그 줄이 보일 때까지 화면을 올린다.
    @discardableResult
    private func scrollToRow(containing text: String, maxSwipes: Int = 5) -> XCUIElement {
        var target = row(containing: text)
        var swipes = 0
        while !(target.exists && target.isHittable) && swipes < maxSwipes {
            app.swipeUp()
            target = row(containing: text)
            swipes += 1
        }
        return target
    }

    /// 홈 맨 위('오늘의 뿌듯 N개')가 보일 때까지 화면을 내린다.
    private func scrollToTop(maxSwipes: Int = 6) {
        let top = element("home.todayCount")
        var swipes = 0
        while !(top.exists && top.isHittable) && swipes < maxSwipes {
            app.swipeDown()
            swipes += 1
        }
    }

    /// 조건이 참이 될 때까지 기다린다 (최소 15초).
    private func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if condition() { return true }
            usleep(300_000)
        } while Date() < deadline
        return condition()
    }

    /// 테스트가 중간에 실패해도 남긴 기록을 치운다 (addTeardownBlock 에서 부른다).
    /// 한국어로 다시 켜고, 홈 개수가 테스트 전보다 많은 동안만 '물 한 잔 마심' 줄을 지운다 (원래 있던 기록은 건드리지 않는다).
    private func cleanUpAddedRecords() {
        guard addedRecords > 0 else { return }
        let savedContinue = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = savedContinue }
        print("[UI test] 테스트가 남긴 기록 \(addedRecords)개를 치워요")
        tolerating("정리 전 앱 종료", Self.launchFailureKeywords) { app.terminate() }
        app.launchArguments = ["-appLanguage", "ko"]
        launchApp()
        tapTab("홈")
        let count = element("home.todayCount")
        guard count.waitForExistence(timeout: 20) else {
            XCTFail("정리하려고 앱을 켰는데 홈 개수 카드가 없어요")
            return
        }
        while addedRecords > 0 {
            scrollToTop()
            guard let current = Int(count.label.filter(\.isNumber)), current > baselineCount else {
                print("[UI test] 오늘 개수가 테스트 전과 같아 더 지울 기록이 없어요: \(count.label)")
                return
            }
            var deleted = false
            for _ in 0..<2 where !deleted {
                scrollToTop()
                deleted = deleteRow(containing: "물 한 잔 마심", menuTitle: "삭제", required: false)
            }
            if !deleted {
                XCTFail("테스트가 남긴 기록을 치우지 못했어요 (남은 \(addedRecords)개)")
                return
            }
        }
    }

    private static let uiQueryTimeoutKeywords = ["timed out while evaluating ui query", "failed to get matching snapshots"]
    private static let launchFailureKeywords = ["failed to launch", "launch progress", "timed out while launching",
                                                "failed to terminate", "failed to launch com.threecheers.app"]

    /// 재시도 중에 기록되는 오류인지 (실패 기록 파일에 따로 표시)
    private var toleratingIssues = false

    /// body 안에서 keywords 를 담은 XCTest 오류(시뮬레이터·UI 질의 시간 초과 등)를 실패로 치지 않는다.
    /// 그런 오류가 났으면 true. 다른 오류는 그대로 실패다.
    @discardableResult
    private func tolerating(_ reason: String, _ keywords: [String], _ body: () -> Void) -> Bool {
        let matched = MatchFlag()
        let options = XCTExpectedFailure.Options()
        options.isStrict = false
        options.issueMatcher = { issue in
            let text = issue.compactDescription.lowercased()
            guard keywords.contains(where: { text.contains($0) }) else { return false }
            matched.value = true
            return true
        }
        let savedContinue = continueAfterFailure
        continueAfterFailure = true
        toleratingIssues = true
        XCTExpectFailure(reason, options: options) { body() }
        toleratingIssues = false
        continueAfterFailure = savedContinue
        if matched.value { print("[UI test] 허용한 오류 후 다시 시도해요: \(reason)") }
        return matched.value
    }

    /// issueMatcher 가 @Sendable 일 수 있어 지역 var 대신 참조 상자에 적는다.
    private final class MatchFlag { var value = false }

    /// 앱 실행. 시뮬레이터가 앱을 띄우지 못하면 앱을 끝내고 한 번 다시 실행한다. 두 번째 실패는 그대로 실패다.
    private func launchApp() {
        let failed = tolerating("시뮬레이터 앱 실행 실패 — 종료 후 한 번 다시 실행", Self.launchFailureKeywords) {
            app.launch()
        }
        if !failed && app.wait(for: .runningForeground, timeout: 15) { return }
        print("[UI test] 앱 실행에 실패해 종료 후 다시 실행해요 (상태: \(app.state.rawValue))")
        shot("launch-retry")
        tolerating("다시 실행 전 앱 종료", Self.launchFailureKeywords) { app.terminate() }
        sleep(3)
        app.launch()
    }

    private var recordingFailure = false

    /// 실패하면 그 순간의 화면과 실패 문구를 캡처 폴더(failures.txt)에 남긴다.
    override func record(_ issue: XCTIssue) {
        if !recordingFailure, app != nil {
            recordingFailure = true
            let testName = name.components(separatedBy: " ").last?.trimmingCharacters(in: CharacterSet(charactersIn: "]")) ?? "test"
            shot(toleratingIssues ? "zz-retry-\(testName)" : "zz-fail-\(testName)")
            if let dir = ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"], !dir.isEmpty {
                let file = URL(fileURLWithPath: dir, isDirectory: true).appendingPathComponent("failures.txt")
                let mark = toleratingIssues ? "(재시도 중 허용) " : ""
                let line = "\(mark)\(testName) line \(issue.sourceCodeContext.location?.lineNumber ?? 0): \(issue.compactDescription)\n"
                if let handle = try? FileHandle(forWritingTo: file) {
                    handle.seekToEndOfFile()
                    handle.write(Data(line.utf8))
                    try? handle.close()
                } else {
                    try? Data(line.utf8).write(to: file)
                }
            }
            recordingFailure = false
        }
        super.record(issue)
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
