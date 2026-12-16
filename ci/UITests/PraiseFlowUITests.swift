import XCTest

/// 사람이 쓰듯 앱을 조작하는 자동 테스트 (GitHub Actions 의 iPhone 시뮬레이터에서 실행).
///
/// 흐름: 텍스트 기록 → 저장 → 앱 재시작 후 유지 확인 → "그때의 뿌듯" 카드 확인
///       → 캘린더 → 결산(주간·월간·연간 그래프) → 길게 눌러 삭제 → 재시작 후 삭제 유지 확인
///
/// - 테스트용 기록은 "[UI test]" 로 시작해 실제 기록과 구분되며, 테스트 마지막에 삭제한다.
/// - 단계별 화면은 UITEST_SCREENSHOT_DIR 폴더(PNG)와 테스트 결과 첨부로 남긴다.
final class PraiseFlowUITests: XCTestCase {
    private var app: XCUIApplication!
    private var shotIndex = 0

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func testWriteRelaunchViewAndDeletePraise() throws {
        let token = String(UUID().uuidString.prefix(6))
        let praiseText = "[UI test \(token)] Took a 30 minute walk today"

        // 1) 처음 화면
        app.launch()
        let startCount = try todayCount()
        shot("home-start")

        // 2) 텍스트 기록 열기 → 입력 → 카테고리(쉼) → 저장
        element("record.text").tap()
        let editor = element("editor.text")
        XCTAssertTrue(editor.waitForExistence(timeout: 5), "작성 화면이 열리지 않았어요")
        editor.tap()
        editor.typeText(praiseText)
        dismissKeyboardTipIfShown()
        element("editor.category.rest").tap()
        shot("editor-filled")

        let save = element("editor.save")
        XCTAssertTrue(save.isEnabled, "저장 버튼이 비활성 상태예요")
        save.tap()

        // 3) 홈에 반영
        XCTAssertTrue(row(containing: token).waitForExistence(timeout: 5), "저장한 칭찬이 홈 목록에 없어요")
        XCTAssertEqual(try todayCount(), startCount + 1, "오늘의 칭찬 개수가 1 늘지 않았어요")
        shot("home-saved")

        // 4) 앱을 완전히 종료했다가 다시 켜도 남아 있는지 (SwiftData 저장 확인)
        app.terminate()
        app.launch()
        XCTAssertTrue(row(containing: token).waitForExistence(timeout: 5), "앱을 다시 켜니 칭찬이 사라졌어요")
        XCTAssertEqual(try todayCount(), startCount + 1, "다시 켠 뒤 개수가 달라요")
        shot("home-after-relaunch")

        // 4-1) "그때의 뿌듯": 앱은 기록 30개 이상일 때 보여 주지만, 테스트에서는 실행 인자로
        //      조건을 "1개 이상, 오늘 기록 포함"으로 낮춰 방금 남긴 실제 기록으로 카드를 확인한다.
        app.terminate()
        app.launchArguments = ["-pastPraiseMinimum", "1", "-pastPraiseIncludesToday", "YES"]
        app.launch()
        let pastCard = element("home.memory")
        XCTAssertTrue(pastCard.waitForExistence(timeout: 5), "홈에 '그때의 뿌듯' 카드가 없어요")
        XCTAssertTrue(pastCard.label.contains("그때의 뿌듯"), "카드 내용이 이상해요: \(pastCard.label)")
        shot("home-past-praise")

        // 기본 조건(30개 이상)으로 다시 켜면 기록이 1개뿐이라 카드가 나오지 않아야 한다.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 10))
        XCTAssertFalse(element("home.memory").exists, "기록이 30개가 안 되는데 '그때의 뿌듯' 카드가 나와요")

        // 5) 캘린더: 오늘 날짜에 기록 표시 + 오늘 목록에 칭찬
        tapTab("캘린더")
        let markedDay = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "뿌듯 기록 있음")).firstMatch
        XCTAssertTrue(markedDay.waitForExistence(timeout: 5), "캘린더에 기록한 날 표시가 없어요")
        XCTAssertTrue(row(containing: token).exists, "캘린더의 오늘 목록에 칭찬이 없어요")
        shot("calendar")

        // 6) 결산: 이번 주 카테고리 '쉼' 집계
        tapTab("결산")
        let restRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "summary.category", "쉼 "))
            .firstMatch
        XCTAssertTrue(restRow.waitForExistence(timeout: 5), "결산에 '쉼' 카테고리 집계가 없어요")
        XCTAssertTrue(element("summary.trend").exists, "주간 흐름 그래프가 없어요")
        shot("summary")

        // 6-1) 월간
        app.buttons["월간"].firstMatch.tap()
        XCTAssertTrue(element("summary.trend").waitForExistence(timeout: 5), "월간 흐름 그래프가 없어요")
        XCTAssertTrue(element("summary.pattern").exists, "월간 패턴 그래프가 없어요")
        shot("summary-month")

        // 6-2) 연간 결산: 하이라이트 · 달별 그래프 · 한 해의 뿌듯 지도 · 카테고리 · 패턴
        app.buttons["연간"].firstMatch.tap()
        XCTAssertTrue(element("summary.highlights").waitForExistence(timeout: 5), "연간 결산 하이라이트가 없어요")
        XCTAssertTrue(element("summary.heatmap").exists, "한 해의 뿌듯 지도가 없어요")
        XCTAssertTrue(restRow.exists, "연간 결산에 '쉼' 카테고리 집계가 없어요")
        shot("summary-year")
        app.swipeUp()
        shot("summary-year-more")
        app.swipeUp()
        shot("summary-year-end")

        // 7) 홈에서 길게 눌러 삭제
        tapTab("홈")
        let savedRow = row(containing: token)
        XCTAssertTrue(savedRow.waitForExistence(timeout: 5))
        savedRow.press(forDuration: 1.2)
        let deleteButton = app.buttons["삭제"].firstMatch
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5), "삭제 메뉴가 나오지 않았어요")
        deleteButton.tap()
        XCTAssertTrue(waitForDisappearance(of: row(containing: token)), "삭제한 칭찬이 남아 있어요")
        XCTAssertEqual(try todayCount(), startCount, "삭제 후 개수가 원래대로 돌아오지 않았어요")
        shot("home-deleted")

        // 8) 다시 켜도 삭제 상태 유지
        app.terminate()
        app.launch()
        XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 5))
        XCTAssertFalse(row(containing: token).exists, "다시 켜니 삭제한 칭찬이 돌아왔어요")
        XCTAssertEqual(try todayCount(), startCount)
        shot("home-after-delete-relaunch")
    }

    // MARK: - 테마 색상

    /// 설정에서 테마를 바꾸면 모든 탭에 바로 적용되고, 앱을 껐다 켜도 기억하는지 확인한다.
    /// 다섯 테마의 홈 화면(음성 기록 카드 테두리 포함)을 차례로 캡처한다.
    /// 다른 테스트에 영향이 없도록 끝에서 기본 테마(라일락)로 되돌린다.
    func testSwitchThemePersistsAndRestoresLilac() throws {
        app.launch()
        tapTab("설정")

        let lilac = element("theme.lilac")
        XCTAssertTrue(lilac.waitForExistence(timeout: 5), "테마 색상 선택이 없어요")
        XCTAssertTrue(isThemeSelected("theme.lilac"), "처음 테마가 라일락이 아니에요")
        shot("theme-settings-default")

        for option in ["lilac", "pink", "blue", "mint", "lemon"] {
            element("theme.\(option)").tap()
            XCTAssertTrue(isThemeSelected("theme.\(option)"), "\(option) 테마가 선택되지 않았어요")
            if option == "pink" { shot("theme-settings-pink") }

            tapTab("홈")
            XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 5), "홈이 열리지 않았어요")
            shot("theme-\(option)-home")

            tapTab("설정")
            XCTAssertTrue(element("theme.\(option)").waitForExistence(timeout: 5), "설정이 열리지 않았어요")
        }

        // 앱을 완전히 종료했다가 다시 켜도 고른 테마가 유지되는지 (연핑크로 확인)
        element("theme.pink").tap()
        XCTAssertTrue(isThemeSelected("theme.pink"), "연핑크 테마가 선택되지 않았어요")
        app.terminate()
        app.launch()
        tapTab("설정")
        XCTAssertTrue(element("theme.pink").waitForExistence(timeout: 5), "설정이 열리지 않았어요")
        XCTAssertTrue(isThemeSelected("theme.pink"), "다시 켜니 연핑크 선택이 사라졌어요")

        // 기본 테마로 되돌려 둔다
        element("theme.lilac").tap()
        XCTAssertTrue(isThemeSelected("theme.lilac"), "라일락으로 되돌리지 못했어요")
        shot("theme-settings-restored")
    }

    // MARK: - 도우미

    private func isThemeSelected(_ identifier: String) -> Bool {
        let swatch = element(identifier)
        return swatch.isSelected || (swatch.value as? String) == "선택됨"
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private func row(containing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "praise.row", text))
            .firstMatch
    }

    /// "오늘의 뿌듯 N개" 에서 N 을 읽는다.
    private func todayCount() throws -> Int {
        let card = element("home.todayCount")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "홈의 오늘의 칭찬 카드가 없어요")
        let digits = card.label.filter(\.isNumber)
        return try XCTUnwrap(Int(digits), "개수를 읽지 못했어요: \(card.label)")
    }

    private func tapTab(_ title: String) {
        let tab = app.tabBars.buttons[title]
        if tab.waitForExistence(timeout: 3) {
            tab.tap()
        } else {
            app.buttons[title].firstMatch.tap()
        }
    }

    /// 시뮬레이터를 처음 쓸 때 키보드 위에 뜨는 iOS 안내("Continue"/"계속")가 있으면 닫는다.
    private func dismissKeyboardTipIfShown() {
        for title in ["Continue", "계속"] {
            let button = app.buttons[title]
            if button.waitForExistence(timeout: 1) {
                button.tap()
                return
            }
        }
    }

    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    private func shot(_ name: String) {
        shotIndex += 1
        let fileName = String(format: "%02d-%@", shotIndex, name)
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
