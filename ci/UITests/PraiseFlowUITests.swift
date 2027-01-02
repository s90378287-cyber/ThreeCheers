import XCTest

/// 사람이 쓰듯 앱을 조작하는 자동 테스트 (GitHub Actions 의 iPhone 시뮬레이터에서 실행).
///
/// 흐름: 텍스트 기록 → 저장 → 앱 재시작 후 유지 확인 → "그때의 뿌듯" 카드 확인
///       → 캘린더 → 길게 눌러 수정(취소하면 그대로 · 저장하면 캘린더·홈에 바로 반영)
///       → 결산(주간·월간·연간 그래프) → 길게 눌러 삭제 → 재시작 후 삭제 유지 확인
///
/// - 테스트용 기록은 "[UI test]" 로 시작해 실제 기록과 구분되며, 테스트 마지막에 삭제한다.
/// - 단계별 화면은 UITEST_SCREENSHOT_DIR 폴더(PNG)와 테스트 결과 첨부로 남긴다.
final class PraiseFlowUITests: XCTestCase {
    private var app: XCUIApplication!
    private var shotIndex = 0

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        // 앱이 만든 카드·꽃 그림(PNG)도 캡처 폴더에 함께 남긴다 (DEBUG 빌드 전용 기능)
        if let dir = ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"], !dir.isEmpty {
            app.launchEnvironment["PPUDUT_EXPORT_DIR"] = dir
        }
    }

    // MARK: - 달마다 꽃씨

    /// 이번 달 꽃씨: 홈에 '꽃씨 도착' 안내가 한 번 나오고, 확인하면 닫히고, 다시 켜도 같은 꽃이 결산 정원에 핀다.
    /// (이름이 testA… 라 다른 테스트보다 먼저 돌아 안내를 닫아 둔다. 이미 닫혀 있으면 정원 꽃 유지만 확인한다.)
    func testAFlowerSeedArrivesOnceAndStays() throws {
        launchApp()
        let dismiss = element("home.seed.dismiss")
        if dismiss.waitForExistence(timeout: 5) {
            let message = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "월의 꽃씨 '")).firstMatch
            XCTAssertTrue(message.exists, "꽃씨 도착 문구가 없어요")
            XCTAssertTrue(message.label.hasSuffix("받았어요! 오늘부터 하나씩 틔워 볼까요?"), "꽃씨 도착 문구가 달라요: \(message.label)")
            shot("home-seed-arrival")
            dismiss.tap()
            XCTAssertTrue(waitForDisappearance(of: dismiss, timeout: 5), "확인을 눌러도 꽃씨 안내가 닫히지 않았어요")
        } else {
            print("[UI test] 이번 달 꽃씨 안내는 이미 닫혀 있어요")
        }
        tapTab("결산")
        let title = element("summary.garden.title")
        XCTAssertTrue(title.waitForExistence(timeout: 5), "결산에 정원이 없어요")
        let firstTitle = title.label

        app.terminate()
        launchApp()
        XCTAssertFalse(element("home.seed.dismiss").waitForExistence(timeout: 3), "닫은 꽃씨 안내가 다시 나왔어요")
        tapTab("결산")
        XCTAssertTrue(element("summary.garden.title").waitForExistence(timeout: 5))
        XCTAssertEqual(element("summary.garden.title").label, firstTitle, "다시 켜니 이번 달 꽃씨가 바뀌었어요")
        shot("summary-garden-seed")
    }


    // MARK: - 하루 3칸 (오늘의 뿌듯 3칸 · 축하 카드)

    /// 홈 '오늘의 뿌듯 3칸': 빈 칸을 눌러 글로 기록 → 칩으로 2·3번째 → 3칸이 차는 순간 축하 카드가 한 번 →
    /// 앱을 다시 열면 카드는 남아도 축하(애니메이션·햅틱)는 반복되지 않음 → 4번째도 막지 않고 '오늘 4개'.
    /// 단계마다 홈 0/3 · 1/3 · 2/3 · 3/3 + 축하 카드를 캡처한다. 테스트가 남긴 기록은 마지막에 지운다.
    func testBTodaySlotsFillAndCelebrateOnce() throws {
        let token = String(UUID().uuidString.prefix(6))
        let firstText = "[UI test \(token)] slot one"
        // 중간에 실패해도 이 테스트가 남긴 기록은 반드시 치운다 (다음 테스트의 오늘 개수·Top 3 에 섞이지 않게)
        addTeardownBlock { [weak self] in self?.cleanUpPendingRecords() }
        // 오늘 축하 기록을 지우고 시작한다 (기록은 건드리지 않음, DEBUG 전용 인자)
        app.launchArguments = ["-resetCheerCelebration", "YES"]
        launchApp()
        app.launchArguments = []

        let slots = element("home.todaySlots")
        XCTAssertTrue(slots.waitForExistence(timeout: 10), "홈에 '오늘의 뿌듯 3칸' 카드가 없어요")
        let start = try todayCount()
        if start > 0 {
            print("[UI test] 오늘 이미 기록이 \(start)개 있어요. 그만큼 찬 칸부터 확인해요")
        }
        assertSlots(count: start)
        XCTAssertFalse(element("home.cheers.celebration").exists && start < 3, "3칸이 차지 않았는데 축하 카드가 보여요")
        shot("slots-home-\(min(start, 3))of3")

        // 1) 비어 있는 첫 칸을 눌러 글 기록 시트 열기 → 저장
        var added = 0
        if start < 3 {
            let emptySlot = element("home.todaySlot.\(start + 1)")
            XCTAssertEqual(emptySlot.label, "빈 칸", "빈 칸이 '빈 칸'으로 읽히지 않아요: \(emptySlot.label)")
            emptySlot.tap()
            let editor = element("editor.text")
            XCTAssertTrue(editor.waitForExistence(timeout: 10), "빈 칸을 눌렀는데 글 기록 시트가 열리지 않았어요")
            editor.tap()
            editor.typeText(firstText)
            dismissKeyboardTipIfShown()
            element("editor.save").tap()
            pendingDeletions.append(token)
            XCTAssertTrue(waitForDisappearance(of: editor), "저장 후 글 기록 시트가 닫히지 않았어요")
            added += 1
            XCTAssertTrue(waitForLabelContaining(element("home.todaySlot.\(start + 1)"), token, timeout: 15),
                          "저장한 칭찬이 \(start + 1)번째 칸에 들어가지 않았어요: \(element("home.todaySlot.\(start + 1)").label)")
            XCTAssertTrue(element("home.todaySlot.\(start + 1)").label.hasPrefix("오늘의 칭찬 \(start + 1)번째: "),
                          "채운 칸 읽기 문구가 달라요: \(element("home.todaySlot.\(start + 1)").label)")
            assertSlots(count: start + added)
            shot("slots-home-\(min(start + added, 3))of3")
        }

        // 2) 칸이 3개 찰 때까지 빠른 칩으로 채운다. 2 → 3 이 되는 순간 축하 카드가 '방금 축하'로 나타난다.
        while start + added < 3 {
            tapChip("water")
            pendingDeletions.append("물 한 잔 마심")
            added += 1
            XCTAssertTrue(waitForLabelContaining(element("home.todayCount"), "\(start + added)개", timeout: 15),
                          "칩을 눌렀는데 오늘 개수가 늘지 않았어요")
            assertSlots(count: start + added)
            if start + added < 3 {
                XCTAssertFalse(element("home.cheers.celebration").exists, "3칸 전에 축하 카드가 나왔어요")
                shot("slots-home-\(start + added)of3")
            }
        }
        let celebration = element("home.cheers.celebration")
        XCTAssertTrue(celebration.waitForExistence(timeout: 15), "3칸을 채웠는데 축하 카드가 없어요")
        if start < 3 {
            XCTAssertEqual(celebration.value as? String, "방금 축하했어요", "3칸이 차는 순간 축하하지 않았어요")
        }
        XCTAssertTrue(celebration.label.hasPrefix("오늘의 3칸 완성. "), "축하 카드 문구가 이상해요: \(celebration.label)")
        let knownMessages = ["활짝 피었어요.", "3/3! 오늘만큼은 나를 충분히 안아 준 하루예요.", "세 번의 칭찬, 그만큼 잘하고 있어요.",
                             "오늘의 뿌듯이 가득 찼어요. 내일의 나도 기대돼요.", "작은 칭찬 세 개가 오늘을 든든하게 만들었어요."]
        XCTAssertTrue(knownMessages.contains { celebration.label.hasSuffix($0) }, "축하 문구가 지침과 달라요: \(celebration.label)")
        shot("slots-home-3of3-celebration")

        // 3) 앱을 다시 열면 카드는 남지만 오늘은 이미 축하했으니 다시 튀어 오르지 않는다
        app.terminate()
        launchApp()
        XCTAssertTrue(element("home.todaySlots").waitForExistence(timeout: 10))
        let again = element("home.cheers.celebration")
        XCTAssertTrue(again.waitForExistence(timeout: 10), "다시 켜니 3/3 인데 축하 카드가 사라졌어요")
        XCTAssertEqual(again.value as? String, "오늘 이미 축하했어요", "다시 켰는데 축하가 반복됐어요")
        XCTAssertEqual(again.label, celebration.label, "같은 날인데 축하 문구가 바뀌었어요")
        shot("slots-home-3of3-relaunch")

        // 4) 4번째도 막지 않는다: 3칸은 그대로, 카운터 옆에 '오늘 N개', 목록에 기록이 늘어난다
        let slotThreeBefore = element("home.todaySlot.3").label
        tapChip("rest")
        pendingDeletions.append("제때 쉼")
        added += 1
        XCTAssertTrue(waitForLabelContaining(element("home.todayCount"), "\(start + added)개", timeout: 15), "4번째 기록이 저장되지 않았어요")
        assertSlots(count: start + added)
        XCTAssertEqual(element("home.todaySlot.3").label, slotThreeBefore, "4번째 기록이 3번째 칸을 바꿨어요")
        XCTAssertEqual(element("home.cheers.celebration").value as? String, "오늘 이미 축하했어요", "4번째에 축하가 다시 나왔어요")
        XCTAssertTrue(scrollToRow(containing: "제때 쉼").exists, "4번째 기록이 오늘 목록에 없어요")
        shot("slots-home-4-list")

        // 5) 테스트로 남긴 기록 지우기 → 칸이 다시 비고 축하 카드도 사라진다
        for text in pendingDeletions { deleteRow(containing: text) }
        scrollBackTo(element("home.todaySlots"))
        XCTAssertEqual(try todayCount(), start, "테스트로 남긴 기록을 지우지 못했어요")
        assertSlots(count: start)
        if start < 3 {
            XCTAssertTrue(waitForDisappearance(of: element("home.cheers.celebration")), "3칸 아래로 줄었는데 축하 카드가 남아 있어요")
        }
        shot("slots-home-cleaned")
    }

    /// 꽃 그림 모음: 라일락·연핑크·연두 테마마다 12종 꽃 단계(0·1·2·3·5개), 꽃머리, 정원,
    /// 분기(많은 달·적은 달·0개)·연간·빈 꽃다발, 꽃다발 카드(1080×1350)를 그림 파일로 남긴다.
    func testFlowerGalleryRendersAllThemes() throws {
        app.launchArguments = ["-renderFlowerGallery", "YES"]
        launchApp()
        let status = element("gallery.status")
        XCTAssertTrue(status.waitForExistence(timeout: 10), "꽃 그림 모음 화면이 없어요")
        XCTAssertTrue(waitForLabel(status, "그림 33장을 남겼어요", timeout: 180), "꽃 그림을 모두 그리지 못했어요: \(status.label)")
        let failed = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "그리지 못했어요")).firstMatch
        XCTAssertFalse(failed.exists, "그리지 못한 그림이 있어요: \(failed.label)")
        if ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"] != nil {
            let missing = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "파일 없음")).firstMatch
            XCTAssertFalse(missing.exists, "그림 파일을 남기지 못했어요: \(missing.label)")
        }
        let card = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "g7-bouquet-card-lilac 1080x1350")).firstMatch
        XCTAssertTrue(card.exists, "꽃다발 카드가 1080×1350 이 아니에요")
        let yearCard = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "g8-year-card-lilac 1080x1920")).firstMatch
        XCTAssertTrue(yearCard.exists, "올해의 뿌듯 카드가 1080×1920 이 아니에요")
        shot("flower-gallery")
    }

    func testWriteRelaunchViewAndDeletePraise() throws {
        let token = String(UUID().uuidString.prefix(6))
        let praiseText = "[UI test \(token)] Took a 30 minute walk today"

        // 1) 처음 화면
        launchApp()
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
        let savedRow = scrollToRow(containing: token)
        XCTAssertTrue(savedRow.exists, "저장한 칭찬이 홈 목록에 없어요")
        XCTAssertEqual(try todayCount(), startCount + 1, "오늘의 칭찬 개수가 1 늘지 않았어요")
        shot("home-saved")

        // 4) 앱을 완전히 종료했다가 다시 켜도 남아 있는지 (SwiftData 저장 확인)
        app.terminate()
        launchApp()
        XCTAssertTrue(scrollToRow(containing: token).exists, "앱을 다시 켜니 칭찬이 사라졌어요")
        XCTAssertEqual(try todayCount(), startCount + 1, "다시 켠 뒤 개수가 달라요")
        shot("home-after-relaunch")

        // 4-1) "그때의 뿌듯": 앱은 기록 30개 이상일 때 보여 주지만, 테스트에서는 실행 인자로
        //      조건을 "1개 이상, 오늘 기록 포함"으로 낮춰 방금 남긴 실제 기록으로 카드를 확인한다.
        app.terminate()
        app.launchArguments = ["-pastPraiseMinimum", "1", "-pastPraiseIncludesToday", "YES"]
        launchApp()
        let pastCard = element("home.memory")
        XCTAssertTrue(pastCard.waitForExistence(timeout: 5), "홈에 '그때의 뿌듯' 카드가 없어요")
        XCTAssertTrue(pastCard.label.contains("그때의 뿌듯"), "카드 내용이 이상해요: \(pastCard.label)")
        shot("home-past-praise")

        // 기본 조건(30개 이상)으로 다시 켜면 기록이 1개뿐이라 카드가 나오지 않아야 한다.
        app.terminate()
        app.launchArguments = []
        launchApp()
        XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 10))
        XCTAssertFalse(element("home.memory").exists, "기록이 30개가 안 되는데 '그때의 뿌듯' 카드가 나와요")

        // 5) 캘린더: 오늘 날짜에 기록 표시 + 오늘 목록에 칭찬
        tapTab("캘린더")
        let markedDay = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "뿌듯 기록 있음")).firstMatch
        XCTAssertTrue(markedDay.waitForExistence(timeout: 5), "캘린더에 기록한 날 표시가 없어요")
        XCTAssertTrue(row(containing: token).exists, "캘린더의 오늘 목록에 칭찬이 없어요")
        shot("calendar")

        // 5-1) 캘린더에서 길게 눌러 수정: 원래 내용·카테고리가 채워져 열리고, 취소하면 아무것도 바뀌지 않는다
        let editedText = praiseText + " and stretched"
        let beforeLabel = scrollToRow(containing: token).label
        var editSheet = openEditMenu(forRowContaining: token)
        XCTAssertTrue(waitForText(editSheet, praiseText, timeout: 5), "수정 시트에 원래 내용이 없어요: \(String(describing: editSheet.value))")
        XCTAssertTrue(waitForLabelContaining(element("editor.editingNote"), "글로 남긴 기록이에요", timeout: 5), "수정 시트에 기록 안내가 없어요")
        XCTAssertTrue(element("editor.category.rest").isSelected, "수정 시트에 원래 카테고리(쉼)가 선택되어 있지 않아요")
        appendInEditor(editSheet, " and stretched")
        shot("edit-calendar-sheet")
        element("editor.cancel").tap()
        XCTAssertTrue(waitForDisappearance(of: editSheet), "취소해도 수정 시트가 닫히지 않았어요")
        XCTAssertFalse(row(containing: "and stretched").exists, "수정을 취소했는데 내용이 바뀌었어요")
        XCTAssertEqual(scrollToRow(containing: token).label, beforeLabel, "수정을 취소했는데 기록이 달라졌어요")

        // 5-2) 다시 수정해 저장: 캘린더에 바로 반영 · 내용 말고는(시각·방식·카테고리) 그대로
        editSheet = openEditMenu(forRowContaining: token)
        appendInEditor(editSheet, " and stretched")
        let saveEdit = element("editor.save")
        XCTAssertEqual(saveEdit.label, "수정한 내용 저장하기", "수정 시트의 저장 버튼 이름이 달라요")
        saveEdit.tap()
        XCTAssertTrue(waitForDisappearance(of: editSheet), "수정을 저장해도 시트가 닫히지 않았어요")
        let editedRow = row(containing: editedText)
        XCTAssertTrue(editedRow.waitForExistence(timeout: 10), "캘린더에 고친 내용이 바로 나오지 않았어요: \(row(containing: token).label)")
        XCTAssertEqual(editedRow.label, beforeLabel.replacingOccurrences(of: praiseText, with: editedText),
                       "고친 뒤 내용 말고 다른 것(시각·방식·카테고리)도 바뀌었어요")
        shot("edit-calendar-saved")

        // 5-3) 홈에도 바로 반영 (기록이 늘지 않고 한 줄만 바뀜)
        tapTab("홈")
        XCTAssertTrue(scrollToRow(containing: editedText).exists, "홈에 고친 내용이 바로 반영되지 않았어요")
        let staleRow = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ AND label CONTAINS %@ AND NOT (label CONTAINS %@)", "praise.row", token, "and stretched"
        )).firstMatch
        XCTAssertFalse(staleRow.exists, "홈에 고치기 전 내용이 남아 있어요: \(staleRow.label)")
        XCTAssertEqual(try todayCount(), startCount + 1, "수정했는데 오늘 개수가 바뀌었어요")
        shot("edit-home-reflected")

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
        let target = scrollToRow(containing: token)
        XCTAssertTrue(target.exists)
        target.press(forDuration: 1.2)
        let deleteButton = app.buttons["삭제"].firstMatch
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5), "삭제 메뉴가 나오지 않았어요")
        deleteButton.tap()
        XCTAssertTrue(waitForDisappearance(of: row(containing: token)), "삭제한 칭찬이 남아 있어요")
        XCTAssertEqual(try todayCount(), startCount, "삭제 후 개수가 원래대로 돌아오지 않았어요")
        shot("home-deleted")

        // 8) 다시 켜도 삭제 상태 유지
        app.terminate()
        launchApp()
        XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 5))
        XCTAssertFalse(row(containing: token).exists, "다시 켜니 삭제한 칭찬이 돌아왔어요")
        XCTAssertEqual(try todayCount(), startCount)
        shot("home-after-delete-relaunch")
    }

    // MARK: - 홈 화면 위젯

    /// 설정 > 홈 화면 위젯: 작은·중간 위젯 미리보기와 상태 (CI Xcode 빌드에는 위젯 확장이 들어 있다).
    /// 위젯 딥링크 ppudut://summary · ppudut://home 으로 탭이 바뀌는지 확인한다.
    /// (실제 홈 화면에 위젯을 올리는 것은 자동 테스트로 할 수 없어 iPhone 에서 확인한다)
    func testWidgetPreviewAndDeepLinks() throws {
        launchApp()
        tapTab("설정")
        let widgetRow = bringIntoView(element("settings.widget"))
        XCTAssertTrue(widgetRow.waitForExistence(timeout: 5), "설정에 홈 화면 위젯 항목이 없어요")
        widgetRow.tap()

        // 위젯 종류별 미리보기: 작은(오늘의 뿌듯 · 이달의 꽃) · 중간(오늘의 기록 3줄 · 빠른 뿌듯 · 이달의 정원) · 잠금 화면(원형 · 사각형)
        XCTAssertTrue(element("widget.preview.small").waitForExistence(timeout: 5), "작은 위젯 미리보기가 없어요")
        for (identifier, name) in [("widget.preview.gardenSmall", "이달의 꽃"), ("widget.preview.todayLines", "오늘의 기록 3줄"),
                                   ("widget.preview.quick", "빠른 뿌듯"), ("widget.preview.medium", "이달의 정원"),
                                   ("widget.preview.lockCircular", "잠금 화면 원형"), ("widget.preview.lockRectangular", "잠금 화면 사각형")] {
            XCTAssertTrue(element(identifier).exists, "\(name) 미리보기가 없어요")
        }
        for section in ["widget.section.small", "widget.section.medium", "widget.section.lock"] {
            XCTAssertTrue(element(section).exists, "위젯 종류 구역이 없어요: \(section)")
        }
        let hint = element("widget.editHint")
        XCTAssertTrue(hint.exists, "위젯 편집 안내가 없어요")
        XCTAssertTrue(hint.label.contains("'위젯 편집'을 누르면 색상과 빠른 칩을 바꿀 수 있어요"), "위젯 편집 안내 문구가 달라요: \(hint.label)")
        XCTAssertTrue(hint.label.contains("앱 테마 따르기") && hint.label.contains("레몬"), "위젯 테마 선택지 안내가 없어요")
        XCTAssertTrue(hint.label.contains("바로 쓰기") && hint.label.contains("이달의 정원"), "열릴 화면 선택지 안내가 없어요")
        let status = element("widget.status")
        XCTAssertTrue(status.exists, "위젯 상태 안내가 없어요")
        XCTAssertTrue(status.label.contains("위젯을 추가할 수 있어요"), "CI 빌드 앱에 위젯 확장이 들어 있지 않아요: \(status.label)")
        shot("settings-widget-preview")
        let mediumSection = element("widget.section.medium")
        scrollTo(mediumSection)
        shot("settings-widget-preview-medium")
        scrollTo(element("widget.status"))
        shot("settings-widget-preview-lock")

        // 위젯을 누르면 여는 주소: 이달의 정원 → 결산, 바로 쓰기 → 홈 + 글 작성 시트, 홈 → 홈
        for (address, tab) in [("ppudut://garden", "결산"), ("ppudut://write", "홈"), ("ppudut://home", "홈")] {
            let note = openDeepLink(address, expectingTab: tab)
            if address == "ppudut://write" {
                // 시트가 탭 막대를 가리므로 글 작성 시트가 뜬 것을 먼저 보고, 닫은 뒤 홈 탭인지 확인한다
                let editorText = element("editor.text")
                XCTAssertTrue(editorText.waitForExistence(timeout: 15), "위젯 주소 \(address) 로 글 작성 시트가 열리지 않았어요 [\(note)] [\(tabDiagnostics())]")
                dismissKeyboardTipIfShown()
                shot("deeplink-write")
                let cancel = app.buttons["취소"].firstMatch
                XCTAssertTrue(cancel.waitForExistence(timeout: 5), "글 작성 시트에 취소 버튼이 없어요")
                cancel.tap()
                XCTAssertTrue(waitForDisappearance(of: editorText), "취소해도 글 작성 시트가 닫히지 않았어요")
            }
            XCTAssertTrue(waitForSelectedTab(tab, timeout: 4), "위젯 주소 \(address) 로 \(tab) 탭이 열리지 않았어요 [\(note)] [\(tabDiagnostics())]")
            if address == "ppudut://garden" {
                XCTAssertTrue(element("summary.garden").waitForExistence(timeout: 5), "이달의 정원 주소로 연 결산에 정원이 없어요")
                let monthSegment = app.buttons["월간"].firstMatch
                XCTAssertTrue(monthSegment.waitForExistence(timeout: 3) && monthSegment.isSelected, "이달의 정원 주소로 열었는데 월간이 아니에요")
                shot("deeplink-garden")
            }
        }
    }

    // MARK: - 음성 기록

    /// 음성 기록: 홈의 음성 기록 카드 → 받아쓰기 시트(큰 마이크·경과 시간·실시간 글) → 카테고리 → 완료
    /// → 홈에 음성 기록으로 저장. 시뮬레이터에는 마이크 소리가 없어 실행 인자 `-voiceScript` 의 문장을
    /// 테스트용 받아쓰기가 낱말씩 흘려보낸다 (실제 마이크·음성 인식은 iPhone 에서 확인).
    /// 이어서 권한 거부 상태의 설정 안내 + 글로 쓰기 전환을 확인한다. 만든 기록은 마지막에 지운다.
    func testVoiceDictationSavesVoicePraise() throws {
        let token = String(UUID().uuidString.prefix(6))
        let marker = "voice\(token)"
        app.launchArguments = ["-voiceScript", "오늘 계단으로 출근하고 점심에 산책도 했어요 \(marker)"]
        launchApp()
        let startCount = try todayCount()

        let voiceCard = element("record.voice")
        XCTAssertTrue(voiceCard.waitForExistence(timeout: 5), "홈에 음성 기록 카드가 없어요")
        XCTAssertTrue(voiceCard.isEnabled, "음성 기록이 아직 '준비 중'이에요")
        XCTAssertFalse(voiceCard.label.contains("준비 중"), "음성 기록에 '준비 중' 배지가 남아 있어요")
        voiceCard.tap()

        XCTAssertTrue(element("voice.mic").waitForExistence(timeout: 5), "음성 기록 시트가 열리지 않았어요")
        XCTAssertTrue(element("voice.elapsed").exists, "경과 시간이 없어요")
        let transcript = element("voice.transcript")
        // 느린 러너에서는 글이 다 들어온 뒤에야 화면을 읽기도 해서(2026-12-17 실행 50014048152), 최소 15초 기다린다
        XCTAssertTrue(waitForText(transcript, "계단으로", timeout: 5), "받아쓴 글이 실시간으로 보이지 않아요")
        shot("voice-sheet-listening")

        let done = element("voice.done")
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: done)
        XCTAssertEqual(XCTWaiter().wait(for: [enabled], timeout: 20), .completed, "받아쓰기가 끝났는데 완료 버튼이 켜지지 않았어요")
        XCTAssertTrue((transcript.value as? String ?? "").contains(marker), "받아쓴 글이 끝까지 들어오지 않았어요: \(String(describing: transcript.value))")
        element("voice.category.growth").tap()
        shot("voice-sheet-done")
        done.tap()

        let saved = scrollToRow(containing: marker)
        XCTAssertTrue(saved.waitForExistence(timeout: 5), "음성으로 남긴 뿌듯이 홈에 없어요")
        XCTAssertTrue(saved.label.contains("음성 기록"), "음성 기록 표시가 없어요: \(saved.label)")
        XCTAssertEqual(try todayCount(), startCount + 1, "음성 기록 뒤 오늘 개수가 1 늘지 않았어요")
        shot("home-voice-saved")

        // 음성 기록도 길게 눌러 고친다: 내용·카테고리만 바뀌고 '음성 기록' 표시와 남긴 시각은 그대로
        let voiceBefore = saved.label
        let voiceEditor = openEditMenu(forRowContaining: marker)
        XCTAssertTrue(waitForText(voiceEditor, marker, timeout: 5), "수정 시트에 음성 기록 내용이 없어요: \(String(describing: voiceEditor.value))")
        XCTAssertTrue(waitForLabelContaining(element("editor.editingNote"), "음성으로 남긴 기록이에요", timeout: 5), "음성 기록 수정 안내가 없어요")
        XCTAssertTrue(element("editor.category.growth").isSelected, "수정 시트에 원래 카테고리(성장)가 선택되어 있지 않아요")
        appendInEditor(voiceEditor, " edited")
        element("editor.category.kindness").tap()
        shot("edit-voice-sheet")
        element("editor.save").tap()
        XCTAssertTrue(waitForDisappearance(of: voiceEditor), "음성 기록 수정을 저장해도 시트가 닫히지 않았어요")
        let editedVoice = scrollToRow(containing: marker)
        XCTAssertTrue(waitForLabelContaining(editedVoice, "edited", timeout: 10), "고친 음성 기록이 홈에 바로 반영되지 않았어요: \(editedVoice.label)")
        XCTAssertTrue(editedVoice.label.contains("음성 기록"), "고친 뒤 음성 기록 표시가 사라졌어요: \(editedVoice.label)")
        XCTAssertTrue(editedVoice.label.contains("친절"), "고친 카테고리(친절)가 보이지 않아요: \(editedVoice.label)")
        XCTAssertFalse(editedVoice.label.contains("성장"), "예전 카테고리(성장)가 남아 있어요: \(editedVoice.label)")
        if let time = voiceBefore.range(of: "(오전|오후) [0-9]{1,2}:[0-9]{2}", options: .regularExpression) {
            XCTAssertTrue(editedVoice.label.contains(String(voiceBefore[time])), "고친 뒤 남긴 시각이 바뀌었어요: \(voiceBefore) → \(editedVoice.label)")
        }
        XCTAssertEqual(try todayCount(), startCount + 1, "음성 기록을 고쳤는데 오늘 개수가 바뀌었어요")
        shot("edit-voice-saved")

        // 권한 거부: 설정 앱 안내 + 글로 쓰기 (다시 실행한 홈의 음성 기록 카드에서 연다)
        app.terminate()
        app.launchArguments = ["-voicePermission", "denied"]
        launchApp()
        let deniedVoice = element("record.voice")
        XCTAssertTrue(deniedVoice.waitForExistence(timeout: 5), "다시 실행한 홈에 음성 기록 카드가 없어요")
        deniedVoice.tap()
        XCTAssertTrue(element("voice.permission").waitForExistence(timeout: 5), "권한 거부 안내가 없어요")
        XCTAssertTrue(element("voice.openSettings").exists, "설정 앱 열기 버튼이 없어요")
        XCTAssertTrue(element("voice.toText").exists, "글로 쓰기 버튼이 없어요")
        XCTAssertFalse(element("voice.done").isEnabled, "글이 없는데 완료 버튼이 켜져 있어요")
        shot("voice-permission-denied")
        element("voice.cancel").tap()
        XCTAssertTrue(waitForDisappearance(of: element("voice.permission")), "취소해도 음성 기록 시트가 닫히지 않았어요")

        // 홈: 기록 버튼 바로 아래에 작성 도움 카드 ('뿌듯함이 잘 안 떠오를 땐' + 질문 3개)
        let hint = element("home.promptHint")
        _ = scrollTo(hint)
        XCTAssertTrue(hint.waitForExistence(timeout: 5), "홈에 '뿌듯함이 잘 안 떠오를 땐' 카드가 없어요")
        for text in ["뿌듯함이 잘 안 떠오를 땐", "오늘 미루지 않고 해낸 일이 있나요?", "누군가에게 친절했던 순간은요?", "힘들었지만 버텨 낸 나에게 한마디 해 주세요."] {
            XCTAssertTrue(hint.label.contains(text), "작성 도움 카드에 '\(text)' 가 없어요: \(hint.label)")
        }
        let voiceCardFrame = element("record.voice").frame
        XCTAssertGreaterThanOrEqual(hint.frame.minY, voiceCardFrame.maxY - 1, "작성 도움 카드가 기록 버튼 아래에 있지 않아요")
        shot("home-prompt-hint")

        // 정리: 음성으로 만든 기록 삭제
        tapTab("홈")
        let target = scrollToRow(containing: marker)
        XCTAssertTrue(target.exists)
        target.press(forDuration: 1.2)
        let deleteButton = app.buttons["삭제"].firstMatch
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 5), "삭제 메뉴가 나오지 않았어요")
        deleteButton.tap()
        XCTAssertTrue(waitForDisappearance(of: row(containing: marker)), "음성 기록을 지우지 못했어요")
        XCTAssertEqual(try todayCount(), startCount)
    }

    // MARK: - 테마 색상

    /// 설정에서 테마를 바꾸면 모든 탭에 바로 적용되고, 앱을 껐다 켜도 기억하는지 확인한다.
    /// 다섯 테마의 홈 화면(음성 기록 카드 테두리 포함)을 차례로 캡처한다.
    /// 다른 테스트에 영향이 없도록 끝에서 기본 테마(라일락)로 되돌린다.
    func testSwitchThemePersistsAndRestoresLilac() throws {
        launchApp()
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
        launchApp()
        tapTab("설정")
        XCTAssertTrue(element("theme.pink").waitForExistence(timeout: 5), "설정이 열리지 않았어요")
        XCTAssertTrue(isThemeSelected("theme.pink"), "다시 켜니 연핑크 선택이 사라졌어요")

        // 기본 테마로 되돌려 둔다
        element("theme.lilac").tap()
        XCTAssertTrue(isThemeSelected("theme.lilac"), "라일락으로 되돌리지 못했어요")
        shot("theme-settings-restored")
    }

    // MARK: - 빠른 뿌듯 칩 · 캘린더 배지 · 랭킹 · 기록 알림

    /// 하루콩 감성으로 더한 네 가지를 실제로 눌러서 확인한다.
    /// 빠른 칩으로 기록 → 캘린더 배지·개수 → 결산 한 달 뿌듯 정원·Top 3(주간·연간) → 설정의 기록 알림 스위치.
    /// 테스트가 남긴 기록은 마지막에 홈에서 지우고, 알림 설정도 꺼 둔다.
    func testQuickChipsCalendarBadgesSummaryRankingAndReminder() throws {
        // 알림 권한 대화상자는 자동 테스트에서 다루기 어려워, 실행 인자로 '허용' 상태를 준다.
        // (스위치를 직접 켜고 끄는 화면 동작과 시간 저장은 그대로 확인한다)
        app.launchArguments = ["-grantNotifications", "YES"]
        // 중간에 실패해도 이 테스트가 남긴 기록은 치운다
        addTeardownBlock { [weak self] in self?.cleanUpPendingRecords() }
        launchApp()
        let start = try todayCount()
        // Top 3 는 이번 주 전체를 센다 → 앞선 테스트가 남긴 기록이 있어도 되게 시작 시점 개수를 기준으로 삼는다
        tapTab("결산")
        XCTAssertTrue(element("summary.garden").waitForExistence(timeout: 15), "결산 화면이 열리지 않았어요")
        let waterRankStart = rankingCount(of: "물 한 잔 마심")
        if waterRankStart > 0 { print("[UI test] 시작할 때 이번 주 '물 한 잔 마심' 이 이미 \(waterRankStart)개 있어요") }
        tapTab("홈")
        XCTAssertTrue(element("home.todayCount").waitForExistence(timeout: 15), "홈으로 돌아오지 않았어요")
        shot("chips-home-empty")

        // 1) 빠른 뿌듯 칩: 탭 한 번으로 오늘의 뿌듯이 저장된다
        tapChip("water")
        pendingDeletions.append("물 한 잔 마심")
        // '+1' 표시는 1.6초만 보였다 사라져서, 느린 CI 러너에서는 화면을 읽는 사이에 지나갈 수 있다.
        // 그래서 못 봐도 실패로 치지 않고 기록만 남긴다 (저장 여부는 바로 아래 개수로 확인한다).
        if !element("quickChip.feedback").waitForExistence(timeout: 3) {
            print("[UI test] '+1' 표시를 읽지 못했어요 (이미 사라졌을 수 있음)")
        }
        shot("chips-home-one")
        XCTAssertEqual(try todayCount(), start + 1, "칩을 눌렀는데 오늘 개수가 늘지 않았어요")
        XCTAssertTrue(row(containing: "물 한 잔 마심").waitForExistence(timeout: 5), "칩으로 남긴 기록이 홈 목록에 없어요")

        // 같은 칩을 또 누르면 한 개 더 (결산 순위에 쌓인다)
        // 칩 1개 → 2개 → 3개일 때 캘린더 배지가 어떻게 바뀌는지도 차례로 확인한다.
        tapTab("캘린더")
        XCTAssertTrue(markedDay(start + 1).waitForExistence(timeout: 5), "캘린더에 \(start + 1)개 배지가 없어요")
        shot("chips-calendar-one")

        tapTab("홈")
        tapChip("water")
        pendingDeletions.append("물 한 잔 마심")
        tapTab("캘린더")
        XCTAssertTrue(markedDay(start + 2).waitForExistence(timeout: 5), "캘린더에 \(start + 2)개 배지가 없어요")
        shot("chips-calendar-two")

        tapTab("홈")
        tapChip("rest")
        pendingDeletions.append("제때 쉼")
        XCTAssertEqual(try todayCount(), start + 3, "칩 세 번을 눌렀는데 개수가 3 늘지 않았어요")
        shot("chips-home-three")

        // 2) 캘린더: 날짜 아래 배지 + 그날 개수
        tapTab("캘린더")
        XCTAssertTrue(markedDay(start + 3).waitForExistence(timeout: 5), "캘린더에 \(start + 3)개 배지가 없어요")
        XCTAssertTrue(element("calendar.monthSummary").exists, "이번 달 모아 보기 요약이 없어요")
        shot("chips-calendar")

        // 3) 결산
        tapTab("결산")

        // 3-0) 한 달 뿌듯 정원: 결산 맨 위에 보이고, 오늘 칸에 꽃이 피고, 달을 바꾸면 꽃이 바뀐다
        XCTAssertTrue(element("summary.garden").waitForExistence(timeout: 5), "결산에 한 달 뿌듯 정원이 없어요")
        let gardenTitle = element("summary.garden.title")
        XCTAssertTrue(gardenTitle.waitForExistence(timeout: 3), "정원 제목이 없어요")
        XCTAssertTrue(gardenTitle.label.contains("월의 정원 · "), "정원 제목이 이상해요: \(gardenTitle.label)")
        let firstGardenTitle = gardenTitle.label
        let todayDay = Calendar(identifier: .gregorian).component(.day, from: Date())
        let todaySpot = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "garden.spot", "\(todayDay)일, 꽃 "))
            .firstMatch
        XCTAssertTrue(todaySpot.waitForExistence(timeout: 3), "오늘 칸에 꽃이 피지 않았어요")
        XCTAssertTrue(todaySpot.label.hasSuffix("꽃 \(start + 3)송이"), "오늘 꽃 송이 수가 오늘 기록 수와 달라요: \(todaySpot.label)")
        let grassSpot = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label ENDSWITH %@", "garden.spot", "아직 꽃이 없어요"))
            .firstMatch
        XCTAssertTrue(grassSpot.exists, "기록 없는 날의 잔디 칸이 없어요")
        shot("summary-garden")

        app.buttons["월간"].firstMatch.tap()
        XCTAssertTrue(element("summary.previous").waitForExistence(timeout: 3), "이전 기간 버튼이 없어요")
        element("summary.previous").tap()          // 지난달
        XCTAssertTrue(waitForLabelChange(gardenTitle, from: firstGardenTitle, timeout: 15), "달을 바꿨어도 꽃이 그대로예요")
        XCTAssertNotEqual(flowerName(gardenTitle.label), flowerName(firstGardenTitle), "지난달과 이번 달의 꽃이 같아요")
        shot("summary-garden-prev-month")
        app.buttons["주간"].firstMatch.tap()        // 원래 보던 기간으로 되돌리기
        XCTAssertTrue(waitForLabel(gardenTitle, firstGardenTitle, timeout: 15), "주간으로 돌아와도 정원이 이번 달로 돌아오지 않았어요 (지금: \(gardenTitle.label))")

        // 3-0-1) 앱을 다시 켜도 같은 달은 같은 꽃 + 테마를 바꾸면 정원 색도 바뀐다 (연핑크로 실행, 저장된 테마는 그대로)
        let savedArguments = app.launchArguments
        app.terminate()
        app.launchArguments = savedArguments + ["-startTheme", "pink"]
        launchApp()
        tapTab("결산")
        XCTAssertTrue(element("summary.garden.title").waitForExistence(timeout: 5), "다시 켠 뒤 정원이 없어요")
        XCTAssertEqual(element("summary.garden.title").label, firstGardenTitle, "앱을 다시 켜니 이번 달 꽃이 바뀌었어요")
        shot("summary-garden-pink")
        app.terminate()
        app.launchArguments = savedArguments
        launchApp()
        tapTab("결산")
        XCTAssertTrue(element("summary.garden").waitForExistence(timeout: 5), "결산에 한 달 뿌듯 정원이 없어요")

        // 3-1) 가장 많이 한 뿌듯 Top 3 (주간 · 연간) — 정원 아래에 있다
        XCTAssertTrue(element("summary.ranking").waitForExistence(timeout: 5), "결산에 '가장 많이 한 뿌듯 Top 3'가 없어요")
        let firstRank = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "summary.ranking.row", "1위"))
            .firstMatch
        XCTAssertTrue(firstRank.waitForExistence(timeout: 3), "랭킹 1위 줄이 없어요")
        XCTAssertTrue(firstRank.label.contains("물 한 잔 마심"), "1위가 가장 많이 누른 칩이 아니에요: \(firstRank.label)")
        XCTAssertEqual(rankingCount(of: "물 한 잔 마심"), waterRankStart + 2,
                       "'물 한 잔 마심' 개수가 시작(\(waterRankStart)개)보다 2개 늘지 않았어요: \(firstRank.label)")
        scrollTo(element("summary.ranking"))
        shot("chips-summary-week")

        // 3-2) 분기: 정원 대신 「나에게 주는 꽃다발」. 이번 달 꽃 + 기록 없는 달은 잎
        let calendar = Calendar(identifier: .gregorian)
        let today = Date()
        let thisMonth = calendar.component(.month, from: today)
        let quarterNumber = (thisMonth - 1) / 3 + 1
        scrollBackTo(app.buttons["분기"].firstMatch).tap()
        let bouquetTitle = element("summary.bouquet.title")
        XCTAssertTrue(bouquetTitle.waitForExistence(timeout: 5), "분기 결산에 꽃다발이 없어요")
        XCTAssertEqual(bouquetTitle.label, "\(quarterNumber)분기의 뿌듯 꽃다발")
        XCTAssertFalse(element("summary.garden").exists, "분기 결산에 한 달 정원이 남아 있어요")
        let monthFlower = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "summary.bouquet.month", "\(thisMonth)월 "))
            .firstMatch
        XCTAssertTrue(monthFlower.waitForExistence(timeout: 3), "꽃다발에 이번 달 꽃이 없어요")
        XCTAssertTrue(monthFlower.label.contains("뿌듯 "), "이번 달 꽃에 개수가 없어요: \(monthFlower.label)")
        let leafMonth = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label ENDSWITH %@", "summary.bouquet.month", "잎으로 채웠어요"))
            .firstMatch
        XCTAssertTrue(leafMonth.exists, "기록 없는 달이 잎으로 채워지지 않았어요")
        XCTAssertTrue(element("summary.bouquet.art").exists, "꽃다발 그림이 없어요")
        shot("summary-bouquet-quarter")

        // 3-3) 나에게 꽃다발 선물하기 → 1080×1350 카드 미리보기 + 공유
        let gift = element("summary.bouquet.gift")
        XCTAssertTrue(gift.waitForExistence(timeout: 3), "꽃다발 선물하기 버튼이 없어요")
        scrollTo(gift)
        gift.tap()
        let preview = element("share.preview")
        XCTAssertTrue(preview.waitForExistence(timeout: 10), "꽃다발 카드 미리보기가 없어요")
        XCTAssertEqual(preview.value as? String, "1080 × 1350 그림", "꽃다발 카드 크기가 달라요")
        XCTAssertTrue(element("share.link").exists, "공유 버튼이 없어요")
        XCTAssertTrue(element("share.save").exists, "사진 저장 버튼이 없어요")
        shot("bouquet-gift-sheet")
        element("share.close").tap()
        XCTAssertTrue(gift.waitForExistence(timeout: 5), "선물 시트를 닫은 뒤 결산으로 돌아오지 않았어요")

        // 3-4) 연간: 올해의 꽃다발
        scrollBackTo(app.buttons["연간"].firstMatch).tap()
        XCTAssertTrue(waitForLabel(bouquetTitle, "\(calendar.component(.year, from: today))년의 나에게 주는 꽃다발", timeout: 15),
                      "연간 꽃다발 제목이 달라요: \(bouquetTitle.label)")
        shot("summary-bouquet-year")

        // 3-5) 올해의 뿌듯 카드 만들기 → 1080×1920 카드 미리보기 + 공유
        let makeCard = element("summary.shareCard.make")
        XCTAssertTrue(makeCard.waitForExistence(timeout: 3), "올해의 뿌듯 카드 만들기 버튼이 없어요")
        scrollTo(makeCard)
        makeCard.tap()
        XCTAssertTrue(preview.waitForExistence(timeout: 10), "올해의 뿌듯 카드 미리보기가 없어요")
        XCTAssertEqual(preview.value as? String, "1080 × 1920 그림", "올해의 뿌듯 카드 크기가 달라요")
        XCTAssertTrue(preview.label.contains("뿌듯 "), "카드 설명이 이상해요: \(preview.label)")
        XCTAssertTrue(element("share.link").exists, "공유 버튼이 없어요")
        shot("year-card-sheet")
        element("share.close").tap()
        XCTAssertTrue(makeCard.waitForExistence(timeout: 5), "카드 시트를 닫은 뒤 결산으로 돌아오지 않았어요")

        XCTAssertTrue(element("summary.ranking").waitForExistence(timeout: 5), "연간 결산에 랭킹이 없어요")
        shot("chips-summary-year")
        scrollTo(element("summary.ranking"))
        shot("chips-summary-year-ranking")

        // 4) 설정: 기록 알림 스위치 + 시간
        tapTab("설정")
        XCTAssertTrue(reminderToggle().waitForExistence(timeout: 5), "설정에 기록 알림 스위치가 없어요")
        XCTAssertEqual(reminderToggle().value as? String, "0", "기록 알림이 처음부터 켜져 있어요")
        shot("settings-reminder-off")

        let becameOn = setReminderSwitch(true)
        if !becameOn {
            let timePickerShown = element("settings.reminderTime").exists
            let texts = app.staticTexts.allElementsBoundByIndex.map(\.label)
                .filter { $0.contains("알림") || $0.contains("권한") }
            XCTFail("기록 알림 스위치가 켜지지 않았어요 · 값=\(String(describing: reminderToggle().value)) · 시간선택=\(timePickerShown) · 위치=\(reminderToggle().frame) · 문구=\(texts)")
        }
        XCTAssertTrue(element("settings.reminderTime").waitForExistence(timeout: 5), "알림 시간 선택이 나타나지 않았어요")
        shot("settings-reminder-on")

        // 되돌리기: 알림 끄기
        XCTAssertTrue(setReminderSwitch(false), "기록 알림을 다시 끄지 못했어요 (값: \(String(describing: reminderToggle().value)))")
        XCTAssertTrue(waitForDisappearance(of: element("settings.reminderTime")), "알림을 껐는데 시간 선택이 남아 있어요")

        // 5) 테스트로 남긴 기록 지우기 (다음 테스트·캡처에 영향을 주지 않도록)
        tapTab("홈")
        for text in pendingDeletions { deleteRow(containing: text) }
        XCTAssertEqual(try todayCount(), start, "테스트로 남긴 기록을 지우지 못했어요")
        shot("chips-home-cleaned")
    }

    // MARK: - 나만의 빠른 뿌듯 칩

    /// 칩 만들기(+ 추가) → 15자 제한·중복 막기 → 1탭 기록 3번 → 다시 켜도 칩·기록 유지 → 결산 Top 3
    /// → 설정 > 빠른 뿌듯 칩 관리(기본 칩 숨기기 · 기본 칩 복원) → 기록 지우기 → 칩 길게 눌러 삭제 → 다시 켜도 삭제 유지
    func testCustomQuickChipAddTapRelaunchRankAndDelete() throws {
        let token = String(UUID().uuidString.prefix(4)).lowercased()
        let title = "Read 10p \(token)"          // 공백 포함 13자
        // 중간에 실패해도 다음 테스트(오늘 개수·Top 3 를 세는 테스트)가 영향받지 않게 남긴 기록·칩을 치운다.
        var finished = false
        addTeardownBlock { [weak self] in
            if !finished { self?.cleanUpCustomChip(title) }
        }
        launchApp()
        let start = try todayCount()

        // 1) 홈 칩 목록 끝의 '+ 추가'
        let addChip = scrollTo(element("quickChip.add"))
        XCTAssertTrue(addChip.waitForExistence(timeout: 5), "빠른 칩 목록에 '+ 추가'가 없어요")
        shot("custom-chip-add-button")
        addChip.tap()
        let field = element("quickChipEditor.title")
        XCTAssertTrue(field.waitForExistence(timeout: 5), "칩 만들기 시트가 열리지 않았어요")
        // 비어 있으면 저장을 눌러도 시트가 그대로 (툴바 버튼의 isEnabled 는 iOS 26 에서 믿기 어려워 동작으로 본다)
        element("quickChipEditor.save").tap()
        XCTAssertTrue(field.waitForExistence(timeout: 2), "문구가 비어 있는데 저장되어 시트가 닫혔어요")

        // 1-1) 15자까지만 받는다
        field.tap()
        field.typeText("Drink water and stretch")       // 23자
        dismissKeyboardTipIfShown()
        let typed = (field.value as? String) ?? ""
        XCTAssertEqual(typed.count, 15, "칩 문구가 15자에서 멈추지 않았어요: '\(typed)'")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20))

        // 1-2) 문구 · 아이콘 · 색 고르고 저장
        field.typeText(title)
        element("quickChipEditor.symbol.book").tap()
        element("quickChipEditor.tint.pink").tap()
        shot("custom-chip-editor")
        element("quickChipEditor.save").tap()
        XCTAssertTrue(waitForDisappearance(of: field), "저장했는데 시트가 닫히지 않았어요")

        let chip = customChip(title)
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "새로 만든 칩이 홈에 없어요: \(title)")

        // 1-3) 같은 문구(대소문자만 다름)는 또 만들 수 없다
        scrollTo(element("quickChip.add")).tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5), "칩 만들기 시트가 다시 열리지 않았어요")
        field.tap()
        field.typeText(title.uppercased())
        XCTAssertTrue(element("quickChipEditor.error").waitForExistence(timeout: 3), "같은 문구인데 중복 안내가 없어요")
        shot("custom-chip-duplicate")
        element("quickChipEditor.save").tap()
        XCTAssertTrue(field.waitForExistence(timeout: 2), "같은 문구인데 저장되어 시트가 닫혔어요")
        element("quickChipEditor.cancel").tap()
        XCTAssertTrue(waitForDisappearance(of: field), "취소했는데 시트가 닫히지 않았어요")

        // 2) 1탭 기록 × 3 (빠른 기록)
        for _ in 0..<3 {
            let target = scrollTo(customChip(title))
            XCTAssertTrue(target.waitForExistence(timeout: 5), "내 칩이 없어요")
            target.tap()
            usleep(400_000)
        }
        XCTAssertEqual(try todayCount(), start + 3, "내 칩을 세 번 눌렀는데 오늘 개수가 3 늘지 않았어요")
        XCTAssertTrue(scrollToRow(containing: title).exists, "내 칩으로 남긴 기록이 홈 목록에 없어요")
        scrollTo(customChip(title))
        shot("custom-chip-home")

        // 3) 다시 켜도 칩과 기록이 그대로
        app.terminate()
        launchApp()
        XCTAssertTrue(scrollTo(customChip(title)).waitForExistence(timeout: 5), "앱을 다시 켜니 내 칩이 사라졌어요")
        XCTAssertEqual(try todayCount(), start + 3, "다시 켠 뒤 오늘 개수가 달라요")
        shot("custom-chip-after-relaunch")

        // 4) 결산 '가장 많이 한 뿌듯 Top 3'에 함께 집계
        tapTab("결산")
        XCTAssertTrue(element("summary.ranking").waitForExistence(timeout: 5), "결산에 Top 3 랭킹이 없어요")
        scrollTo(element("summary.ranking"))
        let rankRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "summary.ranking.row", title))
            .firstMatch
        XCTAssertTrue(rankRow.waitForExistence(timeout: 5), "Top 3 에 내 칩이 없어요")
        XCTAssertTrue(rankRow.label.contains("3개"), "Top 3 의 내 칩 개수가 3개가 아니에요: \(rankRow.label)")
        scrollTo(rankRow)
        shot("custom-chip-ranking")

        // 5) 설정 > 빠른 뿌듯 칩 관리
        tapTab("설정")
        let manage = bringIntoView(element("settings.quickChips"))
        XCTAssertTrue(manage.waitForExistence(timeout: 5), "설정에 '빠른 뿌듯 칩 관리'가 없어요")
        manage.tap()
        let manageRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label BEGINSWITH %@", "settings.chips.row.custom-", title))
            .firstMatch
        XCTAssertTrue(manageRow.waitForExistence(timeout: 5), "칩 관리에 내 칩이 없어요")
        shot("custom-chip-manage")

        // 5-1) 기본 칩 숨기기 → 숨긴 칩 목록 → 기본 칩 복원
        let learnRow = scrollTo(element("settings.chips.row.learn"))
        XCTAssertTrue(learnRow.waitForExistence(timeout: 5), "칩 관리에 '새로 배움'이 없어요")
        learnRow.tap()
        let editorSave = element("quickChipEditor.save")
        if !editorSave.waitForExistence(timeout: 8), learnRow.exists, learnRow.isHittable {
            learnRow.tap()   // 느린 시뮬레이터에서 첫 탭이 목록 스크롤에 먹힌 경우
        }
        XCTAssertTrue(editorSave.waitForExistence(timeout: 8),
                      "기본 칩을 눌렀는데 수정 시트가 열리지 않았어요 · 버튼 \(app.buttons.allElementsBoundByIndex.prefix(12).map(\.label))")
        let remove = scrollTo(element("quickChipEditor.remove"))
        shot("custom-chip-edit-builtin")
        XCTAssertTrue(remove.waitForExistence(timeout: 5),
                      "칩 수정 시트에 숨기기 버튼이 없어요 · 버튼 \(app.buttons.allElementsBoundByIndex.prefix(16).map(\.label))")
        remove.tap()
        let hiddenLearn = scrollTo(element("settings.chips.hidden.learn"))
        XCTAssertTrue(hiddenLearn.waitForExistence(timeout: 5), "숨긴 기본 칩이 '숨긴 칩'에 없어요")
        shot("custom-chip-manage-hidden")
        scrollTo(element("settings.chips.restore")).tap()
        tapRestoreConfirmation()
        XCTAssertTrue(waitForDisappearance(of: element("settings.chips.hidden.learn")), "기본 칩 복원 뒤에도 숨긴 칩이 남아 있어요")
        XCTAssertTrue(scrollBackTo(element("settings.chips.row.learn")).exists, "기본 칩 복원 뒤 '새로 배움'이 돌아오지 않았어요")
        XCTAssertTrue(manageRow.exists || scrollTo(manageRow).exists, "기본 칩 복원 뒤 내 칩이 사라졌어요")

        // 6) 테스트 기록 지우기 → 칩 길게 눌러 삭제
        tapTab("홈")
        deleteRow(containing: title)
        deleteRow(containing: title)
        deleteRow(containing: title)
        XCTAssertEqual(try todayCount(), start, "테스트로 남긴 기록을 지우지 못했어요")
        let chipToDelete = scrollTo(customChip(title))
        XCTAssertTrue(chipToDelete.waitForExistence(timeout: 5), "지울 내 칩이 없어요")
        chipToDelete.press(forDuration: 1.2)
        let deleteChip = app.buttons["칩 삭제"].firstMatch
        XCTAssertTrue(deleteChip.waitForExistence(timeout: 5), "칩을 길게 눌렀는데 '칩 삭제'가 없어요")
        shot("custom-chip-context-menu")
        deleteChip.tap()
        XCTAssertTrue(waitForDisappearance(of: customChip(title)), "칩을 지웠는데 남아 있어요")

        // 7) 다시 켜도 지운 칩은 없고, 기본 칩은 그대로
        app.terminate()
        launchApp()
        XCTAssertTrue(scrollTo(element("quickChip.water")).waitForExistence(timeout: 5), "기본 칩이 없어요")
        XCTAssertFalse(customChip(title).exists, "다시 켜니 지운 칩이 돌아왔어요")
        shot("custom-chip-deleted")
        finished = true
    }

    /// 실패한 나만의 칩 테스트가 남긴 기록·칩·숨긴 기본 칩을 되돌린다 (검사 없이 최대한 치우기만).
    // MARK: - 1.2 나만의 카테고리

    /// 나만의 카테고리: 설정 → 나만의 카테고리 → 새 카테고리("운동NNNN", 아령 · 민트) → 글 기록에서 그 칩을 골라 저장 →
    /// 홈 기록 줄에 이름 → 결산 카테고리별에 "운동NNNN 1개" → 기록 삭제 · 카테고리 숨기기(숨긴 카테고리에 남음).
    /// 실패해도 남긴 기록은 지우고(`pendingDeletions`), 만든 카테고리는 숨긴다.
    /// (숨긴 카테고리와 같은 이름은 다시 못 만들어서, 재시도에 걸리지 않게 이름 끝에 임의의 숫자 4자리를 붙인다.)
    func testCustomCategoryAddPickSummaryAndHide() throws {
        let token = String(UUID().uuidString.prefix(6))
        let name = "운동\(Int.random(in: 1000...9999))"      // 6자 (8자 제한 안)
        let praiseText = "[UI test \(token)] custom category"
        var createdCategory = false
        addTeardownBlock { [weak self] in
            self?.cleanUpPendingRecords()
            if createdCategory { self?.hideCustomCategory(named: name) }
        }
        launchApp()

        // 1) 설정 → 나만의 카테고리 → 새 카테고리
        openCustomCategorySettings()
        let add = scrollTo(element("customCategory.add"))
        XCTAssertTrue(add.waitForExistence(timeout: 10), "나만의 카테고리 화면에 '새 카테고리'가 없어요")
        XCTAssertTrue(element("customCategory.builtIn.rest").exists, "기본 카테고리(쉼)가 목록에 없어요")
        shot("custom-category-manage")
        add.tap()
        let field = element("customCategory.nameField")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "새 카테고리 시트가 열리지 않았어요")
        field.tap()
        field.typeText(name)
        dismissKeyboardTipIfShown()
        element("customCategory.icon.dumbbell").tap()
        element("customCategory.tint.6").tap()
        XCTAssertTrue(element("customCategory.icon.dumbbell").isSelected, "고른 아이콘(아령)이 선택 표시되지 않았어요")
        shot("custom-category-editor")
        element("customCategory.save").tap()
        XCTAssertTrue(waitForDisappearance(of: field), "저장해도 새 카테고리 시트가 닫히지 않았어요")
        createdCategory = true
        let managedRow = customCategoryRow(named: name)
        XCTAssertTrue(managedRow.waitForExistence(timeout: 10), "만든 카테고리가 목록에 없어요: \(name)")
        let rowPrefix = "customCategory.row."
        XCTAssertTrue(managedRow.identifier.hasPrefix(rowPrefix), "카테고리 줄 식별자가 달라요: \(managedRow.identifier)")
        let categoryID = String(managedRow.identifier.dropFirst(rowPrefix.count))
        shot("custom-category-added")

        // 2) 홈 → 글 기록 → 나만의 카테고리 칩 → 저장
        tapTab("홈")
        scrollBackTo(element("record.text"))
        element("record.text").tap()
        let editor = element("editor.text")
        XCTAssertTrue(editor.waitForExistence(timeout: 10), "작성 화면이 열리지 않았어요")
        editor.tap()
        editor.typeText(praiseText)
        dismissKeyboardTipIfShown()
        let chip = element("editor.category.custom.\(categoryID)")
        XCTAssertTrue(chip.waitForExistence(timeout: 10), "작성 화면에 나만의 카테고리 칩이 없어요: \(categoryID)")
        var swipes = 0
        while !chip.isHittable && swipes < 4 {
            element("editor.category.rest").swipeLeft()
            swipes += 1
        }
        chip.tap()
        XCTAssertTrue(chip.isSelected, "나만의 카테고리 칩이 선택되지 않았어요")
        XCTAssertFalse(element("editor.category.rest").isSelected, "기본 카테고리도 함께 선택되어 있어요")
        XCTAssertTrue(element("editor.category.add").exists, "카테고리 줄 끝에 '＋ 새 카테고리' 칩이 없어요")
        shot("custom-category-picked")
        element("editor.save").tap()
        pendingDeletions.append(token)
        XCTAssertTrue(waitForDisappearance(of: editor), "저장해도 작성 화면이 닫히지 않았어요")

        let savedRow = scrollToRow(containing: token)
        XCTAssertTrue(savedRow.waitForExistence(timeout: 10), "저장한 기록이 홈에 없어요")
        XCTAssertTrue(savedRow.label.contains(name), "기록 줄에 나만의 카테고리 이름이 없어요: \(savedRow.label)")
        shot("custom-category-home-row")

        // 3) 결산 카테고리별에 "운동NNNN 1개"
        tapTab("결산")
        let summaryRow = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label BEGINSWITH %@", "summary.category", "\(name) "))
            .firstMatch
        XCTAssertTrue(summaryRow.waitForExistence(timeout: 15), "결산 카테고리별에 '\(name)' 집계가 없어요")
        XCTAssertTrue(summaryRow.label.hasPrefix("\(name) 1개"), "결산 '\(name)' 개수가 달라요: \(summaryRow.label)")
        _ = bringIntoView(summaryRow)
        shot("custom-category-summary")

        // 4) 정리: 기록 삭제 → 카테고리 숨기기 (숨긴 카테고리 섹션에 남는다)
        tapTab("홈")
        scrollBackTo(element("home.todayCount"))
        deleteRow(containing: token)
        hideCustomCategory(named: name)
        createdCategory = false
        XCTAssertTrue(element("customCategory.hidden.\(categoryID)").waitForExistence(timeout: 10),
                      "숨긴 카테고리 목록에 '\(name)'이 없어요")
        shot("custom-category-hidden")
    }

    /// 설정 > 나만의 카테고리 화면을 연다 (이미 열려 있으면 그대로)
    private func openCustomCategorySettings() {
        tapTab("설정")
        if element("customCategory.add").waitForExistence(timeout: 2) { return }
        let link = bringIntoView(element("settings.customCategories"))
        XCTAssertTrue(link.waitForExistence(timeout: 10), "설정에 '나만의 카테고리'가 없어요")
        link.tap()
    }

    private func customCategoryRow(named name: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "customCategory.row.", name))
            .firstMatch
    }

    /// 이름으로 찾은 나만의 카테고리를 숨긴다 (설정 > 나만의 카테고리 → 줄 → '이 카테고리 숨기기'). 없으면 그냥 둔다.
    private func hideCustomCategory(named name: String) {
        openCustomCategorySettings()
        let managed = scrollTo(customCategoryRow(named: name))
        guard managed.waitForExistence(timeout: 5) else {
            print("[UI test] 숨길 카테고리가 목록에 없어요: \(name)")
            return
        }
        managed.tap()
        let hide = scrollTo(element("customCategory.hide"))
        guard hide.waitForExistence(timeout: 10) else {
            XCTFail("카테고리 수정 시트에 '이 카테고리 숨기기'가 없어요")
            return
        }
        hide.tap()
        XCTAssertTrue(waitForDisappearance(of: hide), "숨기기를 눌러도 시트가 닫히지 않았어요")
    }

    // MARK: - 1.2 앱 잠금

    /// 앱 잠금 화면 (DEBUG `-appLockPreview YES`, 설정 값은 바꾸지 않음): 잠금 화면과 '열기' 버튼이 앱을 덮는다.
    /// 시뮬레이터에는 Face ID·암호가 없으므로 버튼을 눌러도 열리지 않고 안내만 나와야 한다.
    /// 실제 Face ID 로 여는 것은 실기기에서 확인한다.
    func testLockScreenPreviewCoversApp() throws {
        app.launchArguments = ["-appLockPreview", "YES"]
        launchApp()
        app.launchArguments = []

        let unlock = element("lock.unlockButton")
        XCTAssertTrue(unlock.waitForExistence(timeout: 20), "잠금 화면에 '열기' 버튼이 없어요")
        XCTAssertTrue(element("lock.screen").exists, "잠금 화면이 없어요")
        XCTAssertTrue(app.staticTexts["잠겨 있어요"].exists, "잠금 화면에 '잠겨 있어요'가 없어요")
        // 없는 요소의 isHittable 은 오류가 나므로 exists 를 먼저 본다 (접근성에서 가려져 없으면 통과)
        let homeSlots = element("home.todaySlots")
        XCTAssertFalse(homeSlots.exists && homeSlots.isHittable, "잠겨 있는데 홈 화면을 누를 수 있어요")
        shot("lock-screen")

        unlock.tap()
        let message = element("lock.message")
        if message.waitForExistence(timeout: 15) {
            print("[UI test] 잠금 안내: \(message.label)")
        }
        XCTAssertTrue(unlock.waitForExistence(timeout: 5), "시뮬레이터에서 확인 없이 잠금이 풀렸어요")
        shot("lock-screen-after-tap")

        // 미리보기는 저장하지 않으므로 그냥 다시 켜면 잠금 화면이 없다
        app.terminate()
        launchApp()
        XCTAssertTrue(element("home.todaySlots").waitForExistence(timeout: 20), "미리보기 뒤 다시 켰는데 홈이 나오지 않았어요")
        XCTAssertFalse(element("lock.unlockButton").exists, "미리보기 뒤에도 잠금 화면이 남아 있어요")
    }

    private func cleanUpCustomChip(_ title: String) {
        app.terminate()
        launchApp()
        tapTab("홈")
        for _ in 0..<5 {
            guard scrollToRow(containing: title).exists else { break }
            guard deleteRow(containing: title, required: false) else { break }
        }
        scrollBackTo(element("home.todayCount"))
        let chip = scrollTo(customChip(title))
        if chip.exists, chip.isHittable {
            chip.press(forDuration: 1.2)
            let deleteChip = app.buttons["칩 삭제"].firstMatch
            if deleteChip.waitForExistence(timeout: 3) { deleteChip.tap() }
        }
        tapTab("설정")
        let manage = bringIntoView(element("settings.quickChips"))
        guard manage.waitForExistence(timeout: 3), manage.isHittable else { return }
        manage.tap()
        let show = scrollTo(element("settings.chips.show.learn"))
        if show.exists, show.isHittable { show.tap() }
    }

    // MARK: - 기록 알림 켜기 · 끄기 · 시간

    /// 기록 알림: 켜면 오후 9:30 예약 → 오전 8:00 으로 바꾸면 바로 다시 예약 → 다시 켜도 켜짐·8:00 유지
    /// → 끄면 예약 취소 → 다시 켜도 꺼짐 유지(시간 8:00 은 저장됨).
    /// '예약 상태' 줄은 설정 값이 아니라 알림 센터에 실제로 예약된 알림을 읽은 값이다.
    func testReminderTimeChangeRelaunchAndOff() throws {
        // 실제 알림 센터에 예약이 들어가는지 보려면 진짜 권한이 있어야 한다
        // (권한 없이 add 하면 시스템이 예약을 받지 않는다). 그래서 이 테스트는 실행 인자로 권한을 흉내 내지 않고,
        // 스위치를 켤 때 뜨는 시스템 알림에서 '허용'을 누른다. 한 번 허용하면 시뮬레이터에 남는다.
        // 처음 실행만 저장된 알림 설정을 지워 기본값(오후 9:30)에서 시작한다. (다시 시도해도 같은 출발점)
        app.launchArguments = ["-resetReminder", "YES"]
        launchApp()
        app.launchArguments = []
        openReminderSettings()
        XCTAssertTrue(setReminderSwitch(false), "시작할 때 기록 알림을 끄지 못했어요")
        let status = element("settings.reminderStatus")
        XCTAssertTrue(waitForLabelContaining(status, "예약된 알림이 없어요", timeout: 5), "꺼져 있는데 예약 상태가 달라요: \(status.label)")

        // 1) 켜기 → 기본 오후 9:30 예약
        XCTAssertTrue(setReminderSwitch(true), "기록 알림을 켜지 못했어요")
        XCTAssertTrue(element("settings.reminderTime").waitForExistence(timeout: 5), "알림 시간 선택이 없어요")
        XCTAssertTrue(waitForLabelContaining(status, "매일 오후 9:30에 알림이 예약되어", timeout: 5),
                      "켰는데 오후 9:30 예약이 없어요: \(status.label) · \(reminderWarning())")
        shot("reminder-on-default")

        // 2) 오전 8:00 으로 바꾸면 바로 그 시간으로 다시 예약
        if let problem = setReminderTimeToEightAM() {
            XCTFail("알림 시간을 오전 8:00 으로 바꾸지 못했어요: \(problem)")
        }
        XCTAssertTrue(waitForLabelContaining(status, "매일 오전 8:00에 알림이 예약되어", timeout: 5),
                      "시간을 바꿨는데 예약이 오전 8:00 이 아니에요: \(status.label) · \(reminderWarning())")
        XCTAssertTrue(staticText(containing: "매일 오전 8:00에 오늘의 뿌듯").exists, "안내 문구가 오전 8:00 으로 바뀌지 않았어요")
        shot("reminder-time-8am")

        // 3) 앱을 다시 켜도 켜짐 + 오전 8:00 그대로
        app.terminate()
        launchApp()
        openReminderSettings()
        XCTAssertEqual(reminderToggle().value as? String, "1", "다시 켜니 기록 알림이 꺼져 있어요")
        XCTAssertTrue(waitForLabelContaining(element("settings.reminderStatus"), "매일 오전 8:00에 알림이 예약되어", timeout: 5),
                      "다시 켠 뒤 예약이 오전 8:00 이 아니에요: \(element("settings.reminderStatus").label)")
        shot("reminder-after-relaunch")

        // 4) 끄면 예약된 알림을 바로 지운다
        XCTAssertTrue(setReminderSwitch(false), "기록 알림을 끄지 못했어요")
        XCTAssertTrue(waitForDisappearance(of: element("settings.reminderTime")), "껐는데 시간 선택이 남아 있어요")
        XCTAssertTrue(waitForLabelContaining(element("settings.reminderStatus"), "예약된 알림이 없어요", timeout: 5),
                      "껐는데 예약이 남아 있어요: \(element("settings.reminderStatus").label)")
        shot("reminder-off")

        // 5) 다시 켜도 꺼짐 그대로, 예약 없음, 바꾼 시간(오전 8:00)은 저장되어 있음
        app.terminate()
        launchApp()
        openReminderSettings()
        XCTAssertEqual(reminderToggle().value as? String, "0", "다시 켜니 기록 알림이 다시 켜져 있어요")
        XCTAssertTrue(waitForLabelContaining(element("settings.reminderStatus"), "예약된 알림이 없어요", timeout: 5),
                      "꺼 둔 뒤 다시 켰는데 예약이 있어요: \(element("settings.reminderStatus").label)")
        XCTAssertTrue(staticText(containing: "매일 오전 8:00에 오늘의 뿌듯").exists, "꺼 둔 사이 저장한 시간(오전 8:00)이 사라졌어요")
        shot("reminder-off-after-relaunch")
    }

    // MARK: - 도우미

    /// 직접 만든 빠른 칩 (id 는 앱이 정하므로 문구로 찾는다)
    private func customChip(_ title: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "quickChip.custom-", title))
            .firstMatch
    }

    /// '기본 칩 복원' 확인 버튼 (iPhone 에서는 아래에서 올라오는 선택 창)
    private func tapRestoreConfirmation() {
        let byID = element("settings.chips.restore.confirm")
        if byID.waitForExistence(timeout: 3) {
            byID.tap()
            return
        }
        let inSheet = app.sheets.buttons["기본 칩 복원"].firstMatch
        if inSheet.exists {
            inSheet.tap()
            return
        }
        let buttons = app.buttons.matching(NSPredicate(format: "label == %@", "기본 칩 복원"))
        XCTAssertGreaterThan(buttons.count, 1, "기본 칩 복원 확인 창이 나오지 않았어요")
        buttons.element(boundBy: buttons.count - 1).tap()
    }

    /// 설정 탭을 열고 '기록 알림' 줄이 보이게 한다
    private func openReminderSettings() {
        tapTab("설정")
        bringIntoView(element("settings.reminderStatus"))
        XCTAssertTrue(reminderToggle().waitForExistence(timeout: 5), "설정에 기록 알림 스위치가 없어요")
    }

    private func reminderWarning() -> String {
        app.staticTexts.allElementsBoundByIndex.map(\.label).filter { $0.contains("알림") && $0.contains("못했") || $0.contains("권한") }.joined(separator: " / ")
    }

    private func staticText(containing text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func waitForLabelContaining(_ element: XCUIElement, _ text: String, timeout: TimeInterval) -> Bool {
        // 느린 러너에서는 화면을 한 번 읽는 데도 몇 초 걸려서, 최소 15초는 기다린다
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if element.exists && element.label.contains(text) { return true }
            usleep(500_000)
        } while Date() < deadline
        return element.exists && element.label.contains(text)
    }

    /// 글 상자처럼 글이 label 이 아니라 value 에 들어가는 요소도 함께 본다 (최소 15초)
    private func waitForText(_ element: XCUIElement, _ text: String, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        func found() -> Bool {
            guard element.exists else { return false }
            return element.label.contains(text) || (element.value as? String ?? "").contains(text)
        }
        repeat {
            if found() { return true }
            usleep(500_000)
        } while Date() < deadline
        return found()
    }

    /// '알림 시간'을 눌러 시간 휠을 열고 오전 8:00 으로 돌린 뒤 닫는다. 실패하면 이유를 돌려준다.
    /// 오전/오후 휠은 지금 값의 언어("오후"/"PM")에 맞춰 돌리고, 시·분 휠은 숫자만 넘긴다.
    private func setReminderTimeToEightAM() -> String? {
        let picker = element("settings.reminderTime")
        guard picker.waitForExistence(timeout: 5) else { return "시간 선택이 없어요" }
        let innerButton = picker.buttons.firstMatch
        if innerButton.exists && innerButton.isHittable {
            innerButton.tap()
        } else {
            picker.coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.5)).tap()
        }
        let wheels = app.pickerWheels
        guard wheels.firstMatch.waitForExistence(timeout: 5) else {
            return "시간 휠이 열리지 않았어요 · 버튼=\(app.buttons.allElementsBoundByIndex.prefix(12).map(\.label))"
        }
        let values = (0..<wheels.count).map { wheels.element(boundBy: $0).value as? String ?? "" }
        let numeric = values.indices.filter { values[$0].contains(where: \.isNumber) }
        let period = values.indices.first { !values[$0].isEmpty && !values[$0].contains(where: \.isNumber) }
        guard numeric.count >= 2 else { return "휠 값을 알 수 없어요: \(values)" }

        if let period {
            let current = values[period]
            let target = current.contains("오") ? "오전" : (current.uppercased().contains("M") ? "AM" : current)
            if current != target { wheels.element(boundBy: period).adjust(toPickerWheelValue: target) }
        }
        // 휠이 보여 주는 값("9시", "30분")과 돌릴 때 쓰는 값("8", "00")은 모양이 달라서 숫자만 넘긴다.
        // (2026-12-17 실행 50000919755: '8시'는 1…12 중 하나가 아니라서 실패)
        let hour = adjustWheel(wheels.element(boundBy: numeric[0]), to: period == nil ? "08" : "8")
        let minute = adjustWheel(wheels.element(boundBy: numeric[1]), to: "00")
        let after = (0..<wheels.count).map { wheels.element(boundBy: $0).value as? String ?? "" }

        // 휠 밖(화면 위쪽)을 눌러 닫는다
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        _ = waitForDisappearance(of: wheels.firstMatch, timeout: 3)
        // 휠 값 모양을 읽지 못하면(숫자가 아니면) 예약 상태 줄로 확인하도록 넘긴다
        let wrongHour = Int(hour.filter(\.isNumber)).map { $0 != 8 } ?? !after.joined().contains("8")
        let wrongMinute = Int(minute.filter(\.isNumber)).map { $0 != 0 } ?? false
        return wrongHour || wrongMinute ? "휠 값이 8:00 이 아니에요: \(values) → \(after)" : nil
    }

    /// 휠을 목표 값으로 돌린 뒤 실제로 멈춘 값을 읽는다. 느린 러너에서는 휠이 한 칸 지나쳐 멈출 때가 있어
    /// (2026-12-19 실행 50411523113 2번째 시도: 분 휠이 '01'에 멈춰 오전 8:01 로 예약됨) 다를 때만 최대 3번 다시 돌린다.
    @discardableResult
    private func adjustWheel(_ wheel: XCUIElement, to target: String) -> String {
        let wanted = Int(target)
        var value = ""
        for _ in 0..<3 {
            wheel.adjust(toPickerWheelValue: target)
            usleep(500_000)
            value = wheel.value as? String ?? ""
            guard let stopped = Int(value.filter(\.isNumber)), stopped != wanted else { break }
            print("[UI test] 휠이 \(target) 이 아니라 '\(value)' 에 멈췄어요. 다시 돌려요")
        }
        return value
    }

    /// 화면 아래(떠 있는 탭 막대 뒤)에 있으면 천천히 올려 화면 위쪽 70% 안으로 가져온다.
    /// Form 은 화면 밖 줄을 아직 만들지 않으므로, 없는 요소도 올리면서 기다린다.
    @discardableResult
    private func bringIntoView(_ target: XCUIElement, maxSwipes: Int = 8) -> XCUIElement {
        let limit = app.windows.firstMatch.frame.height * 0.7
        var swipes = 0
        while swipes < maxSwipes && !(target.exists && target.isHittable && target.frame.maxY < limit) {
            app.swipeUp(velocity: .slow)
            swipes += 1
        }
        return target
    }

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

    /// 캘린더에서 그날 기록 개수가 적힌 날짜 칸을 찾는다. (예: "뿌듯 기록 있음, 2개")
    private func markedDay(_ count: Int) -> XCUIElement {
        app.buttons
            .matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "뿌듯 기록 있음", "\(count)개"))
            .firstMatch
    }

    /// 홈의 빠른 칩을 누른다.
    /// 칩이 바로 안 보이면 (1) 홈 탭이 선택됐는지 확인해 다시 누르고 (2) 화면을 천천히 올려(최대 8번)
    /// LazyVGrid 가 아직 만들지 않은 칩도 찾고 (3) 그래도 없으면 위로 되돌려 본다.
    /// 끝내 못 찾으면 그 순간의 화면 트리·스크린샷을 캡처 폴더에 남기고 실패한다.
    private func tapChip(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let chip = element("quickChip.\(id)")
        if !chip.waitForExistence(timeout: 15) {
            if !waitForSelectedTab("홈", timeout: 1) {
                print("[UI test] 빠른 칩 \(id) 를 찾는데 홈 탭이 아니에요 [\(tabDiagnostics())]")
                tapTab("홈")
            }
            var swipes = 0
            while !chip.waitForExistence(timeout: 2) && swipes < 8 {
                app.swipeUp(velocity: .slow)
                swipes += 1
            }
            swipes = 0
            while !chip.waitForExistence(timeout: 2) && swipes < 8 {
                app.swipeDown(velocity: .slow)
                swipes += 1
            }
        }
        guard chip.waitForExistence(timeout: 5) else {
            saveScreenState("chip-missing-\(id)")
            XCTFail("빠른 칩이 없어요: \(id) [\(tabDiagnostics())]", file: file, line: line)
            return
        }
        var attempts = 0
        while !chip.isHittable && attempts < 10 {
            usleep(200_000)
            attempts += 1
        }
        if !chip.isHittable { _ = bringIntoView(chip) }
        chip.tap()
    }

    /// 지금 화면의 접근성 트리(app.debugDescription)와 스크린샷을 캡처 폴더·테스트 결과에 남긴다 (실패 원인 확인용).
    private func saveScreenState(_ name: String) {
        let tree = app.debugDescription
        let attachment = XCTAttachment(string: tree)
        attachment.name = "\(name)-tree"
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"], !dir.isEmpty {
            let folder = URL(fileURLWithPath: dir, isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try? Data(tree.utf8).write(to: folder.appendingPathComponent(String(format: "%02d-%@-tree.txt", shotIndex + 1, name)))
        }
        shot(name)
    }

    /// 설정의 '기록 알림' 스위치. 스위치 요소로 먼저 찾고, 없으면 식별자로 찾는다.
    private func reminderToggle() -> XCUIElement {
        let switchElement = app.switches["settings.reminderToggle"].firstMatch
        if switchElement.exists { return switchElement }
        return element("settings.reminderToggle")
    }

    /// '기록 알림' 스위치를 원하는 상태로 만든다.
    /// SwiftUI 스위치의 접근성 요소는 행 전체라서, 행 오른쪽 끝(스위치 위치)을 먼저 누르고
    /// 그래도 안 되면 스위치 자체·행 순서로 시도한다.
    @discardableResult
    private func setReminderSwitch(_ on: Bool) -> Bool {
        let expected = on ? "1" : "0"
        // 떠 있는 탭 막대 뒤에 가려져 있으면 탭 막대를 누르게 되므로 화면 위쪽으로 올린다
        bringIntoView(reminderToggle())
        XCTAssertTrue(reminderToggle().waitForExistence(timeout: 5), "기록 알림 스위치가 없어요")
        if (reminderToggle().value as? String) == expected { return true }

        func tapSwitchCoordinate() {
            reminderToggle().coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        }
        func tapInnerSwitch() {
            let inner = reminderToggle().switches.firstMatch
            if inner.exists && inner.isHittable { inner.tap() }
        }
        func tapRow() {
            reminderToggle().tap()
        }

        for (index, tap) in [tapSwitchCoordinate, tapInnerSwitch, tapRow].enumerated() {
            tap()
            // 실행 인자로 권한을 줘 둔 경우에는 대화상자가 뜨지 않는다.
            let waitsForAlert = !app.launchArguments.contains("-grantNotifications")
            if on, waitsForAlert { allowNotificationsIfAsked(timeout: index == 0 ? 12 : 6) }
            if waitForValue(reminderToggle(), expected, timeout: index == 0 ? 4 : 5) { return true }
        }

        // 화면을 다시 그리면 상태가 반영될 수도 있다 (느린 러너: 더 누르지 않고 15초까지 기다린다)
        tapTab("홈")
        tapTab("설정")
        bringIntoView(reminderToggle())
        return waitForValue(reminderToggle(), expected, timeout: 15)
    }

    /// 오늘 N개일 때 3칸 카드: 카운터 읽기 값(3칸 중 N칸 / 모두 + 오늘 N개)과 칸마다 채움·빈 칸.
    private func assertSlots(count: Int, file: StaticString = #filePath, line: UInt = #line) {
        let counter = element("home.todayCount")
        XCTAssertTrue(counter.waitForExistence(timeout: 10), "3칸 카운터가 없어요", file: file, line: line)
        let filled = min(count, 3)
        var expectedValue = filled == 3 ? "3칸 모두 채웠어요" : "3칸 중 \(filled)칸 채웠어요"
        if count > 3 { expectedValue += ", 오늘 \(count)개" }
        XCTAssertTrue(waitForValue(counter, expectedValue, timeout: 15),
                      "카운터가 \(count)개에 맞지 않아요: \(String(describing: counter.value))", file: file, line: line)
        for index in 1...3 {
            let slot = element("home.todaySlot.\(index)")
            XCTAssertTrue(slot.exists, "\(index)번째 칸이 없어요", file: file, line: line)
            if index <= filled {
                XCTAssertTrue(slot.label.hasPrefix("오늘의 칭찬 \(index)번째: "), "\(index)번째 칸이 채워지지 않았어요: \(slot.label)",
                              file: file, line: line)
            } else {
                XCTAssertEqual(slot.label, "빈 칸", "\(index)번째 칸이 비어 있지 않아요", file: file, line: line)
            }
        }
    }

    /// "오늘의 뿌듯 N개" 에서 N 을 읽는다.
    private func todayCount() throws -> Int {
        let card = element("home.todayCount")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "홈의 오늘의 칭찬 카드가 없어요")
        let digits = card.label.filter(\.isNumber)
        return try XCTUnwrap(Int(digits), "개수를 읽지 못했어요: \(card.label)")
    }

    /// 위젯이 여는 주소를 연다. 먼저 시스템으로 연다 (홈 화면 위젯을 눌렀을 때와 같은 길).
    /// 시스템이 "'뿌듯'에서 열까요?" 를 물으면 '열기' 를 누른다. 그래도 탭이 안 바뀌면 XCUIApplication.open 으로 한 번 더.
    /// 돌려주는 글은 실패했을 때 원인을 알 수 있도록 무엇을 보았는지 적은 것 (CI 로그에는 실패 문구만 남는다).
    @discardableResult
    private func openDeepLink(_ address: String, expectingTab tab: String) -> String {
        let url = URL(string: address)!
        var seen: [String] = []
        XCUIDevice.shared.system.open(url)
        seen.append("system.open")
        tapOpenPromptIfShown(&seen)
        if waitForSelectedTab(tab, timeout: 6) { return seen.joined(separator: "; ") }
        app.open(url)
        seen.append("app.open")
        tapOpenPromptIfShown(&seen)
        seen.append("앱 상태 \(app.state.rawValue)")
        return seen.joined(separator: "; ")
    }

    private func tapOpenPromptIfShown(_ seen: inout [String]) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline {
            let alert = springboard.alerts.firstMatch
            if alert.exists {
                let note = "알림 '\(alert.label)' 버튼 \(alert.buttons.allElementsBoundByIndex.map(\.label))"
                if !seen.contains(note) { seen.append(note) }
            }
            for title in ["열기", "Open"] {
                let button = springboard.buttons[title]
                if button.exists && button.isHittable {
                    button.tap()
                    seen.append("'\(title)' 누름")
                    return
                }
            }
            if app.state == .runningForeground && !alert.exists { return }
            usleep(300_000)
        }
    }

    /// 지금 선택된 탭과 화면 제목 (실패 문구용)
    private func tabDiagnostics() -> String {
        let tabs = app.tabBars.buttons.allElementsBoundByIndex.map { "\($0.label)\($0.isSelected ? "*" : "")" }
        let titles = app.navigationBars.allElementsBoundByIndex.map(\.identifier)
        return "탭 \(tabs) 제목 \(titles) 앱 상태 \(app.state.rawValue)"
    }

    /// 아래 탭 막대에서 그 탭이 선택될 때까지 기다린다.
    private func waitForSelectedTab(_ title: String, timeout: TimeInterval) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let barTab = app.tabBars.buttons[title]
            let tab = barTab.exists ? barTab : app.buttons[title].firstMatch
            if tab.exists && tab.isSelected { return true }
            usleep(300_000)
        }
        return false
    }

    /// 아래 탭을 누르고, 그 탭이 실제로 선택될 때까지 기다린다 (최소 15초).
    /// 느린 러너에서 누름이 먹히지 않고 이전 탭에 머문 적이 있어서(2026-12-21 main 실행 50815671391,
    /// 캘린더 → 홈 이 바뀌지 않아 홈의 빠른 칩을 못 찾음) 선택이 안 되면 한 번 더 누른다.
    private func tapTab(_ title: String) {
        for attempt in 1...2 {
            let tab = app.tabBars.buttons[title]
            if tab.waitForExistence(timeout: 3) {
                tab.tap()
            } else {
                app.buttons[title].firstMatch.tap()
            }
            if waitForSelectedTab(title, timeout: 15) { return }
            print("[UI test] '\(title)' 탭을 \(attempt)번 눌렀는데 선택되지 않았어요 [\(tabDiagnostics())]")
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

    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    private func waitForValue(_ element: XCUIElement, _ value: String, timeout: TimeInterval) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// 알림 권한 시스템 알림이 뜨면 '허용'을 누른다.
    /// 스프링보드와 앱 양쪽을 번갈아 보며, 알림이 보이면 그 안의 버튼 이름을 기록에 남긴다.
    private func allowNotificationsIfAsked(timeout: TimeInterval = 20) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deadline = Date().addingTimeInterval(timeout)
        var loggedAlert = false

        while Date() < deadline {
            for title in ["허용", "Allow"] {
                let hosts: [XCUIApplication] = [springboard, app]
                for host in hosts {
                    let button = host.buttons[title]
                    if button.exists && button.isHittable {
                        button.tap()
                        print("[UI test] 알림 권한 알림에서 '\(title)' 을 눌렀어요")
                        return
                    }
                }
            }

            if !loggedAlert {
                let appAlert = app.alerts.firstMatch
                let systemAlert = springboard.alerts.firstMatch
                if appAlert.exists || systemAlert.exists {
                    let labels = appAlert.exists
                        ? appAlert.buttons.allElementsBoundByIndex.map(\.label)
                        : systemAlert.buttons.allElementsBoundByIndex.map(\.label)
                    print("[UI test] 알림 권한 알림 버튼들: \(labels)")
                    loggedAlert = true
                }
            }
            usleep(500_000)
        }
        print("[UI test] 알림 권한 알림을 찾지 못했어요")
    }

    /// 기록 한 줄을 길게 눌러 메뉴(수정 · 삭제)를 열고 '수정'을 누른다. 열린 수정 시트의 글 상자를 돌려준다.
    private func openEditMenu(forRowContaining text: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let target = scrollToRow(containing: text)
        XCTAssertTrue(target.exists, "고칠 기록이 없어요: \(text)", file: file, line: line)
        target.press(forDuration: 1.2)
        let editButton = app.buttons["수정"].firstMatch
        XCTAssertTrue(editButton.waitForExistence(timeout: 10), "길게 눌러도 수정 메뉴가 나오지 않았어요", file: file, line: line)
        XCTAssertTrue(app.buttons["삭제"].firstMatch.exists, "길게 누른 메뉴에 삭제가 없어요", file: file, line: line)
        editButton.tap()
        let editor = element("editor.text")
        XCTAssertTrue(editor.waitForExistence(timeout: 15), "수정 시트가 열리지 않았어요", file: file, line: line)
        return editor
    }

    /// 수정 시트의 글 끝에 글을 덧붙인다. 글 상자 오른쪽 아래 빈 곳을 눌러 커서를 글 끝에 둔다.
    private func appendInEditor(_ editor: XCUIElement, _ suffix: String) {
        editor.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.9)).tap()
        dismissKeyboardTipIfShown()
        editor.typeText(suffix)
    }

    /// 기록 한 줄을 길게 눌러 지운다.
    /// - 길게 누르기 전에 그 줄이 머리말·탭 막대에 가리지 않게 화면 가운데 쪽으로 옮긴다.
    /// - 메뉴는 최소 15초 기다린다. CI 실패 화면(2026-12-29)에서 메뉴(수정·삭제)는 떠 있었고 실패는
    ///   XCTest 의 "Timed out while evaluating UI query" 였다 → 그 오류는 허용하고 메뉴를 닫은 뒤 한 번 더 길게 누른다.
    /// - 메뉴 항목은 button 과 menuItem 둘 다 찾고, 찾은 종류를 캡처 폴더 menu-elements.txt 에 남긴다.
    /// - 같은 글의 줄이 여러 개일 수 있어 그 글을 가진 줄 수가 줄어든 것으로 지워졌는지 본다.
    /// 지우면 정리 목록(pendingDeletions)에서도 뺀다.
    @discardableResult
    private func deleteRow(containing text: String, required: Bool = true,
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
                // 앞선 시도에서 실제로는 지워졌으면 또 지우지 않는다
                if rows.count < countBefore { return markDeleted(text) }
                _ = scrollToRow(containing: text)
            }
            if !ensureVisible(target) {
                print("[UI test] 지울 줄이 화면 안에 다 들어오지 않았어요 (\(attempt)번째): \(text) \(target.frame)")
            }
            var menuItem: XCUIElement?
            tolerating("길게 누른 뒤 메뉴 대기 중 UI 질의 시간 초과", Self.uiQueryTimeoutKeywords) {
                target.press(forDuration: 1.2)
                menuItem = waitForMenuItem("삭제", timeout: 15)
            }
            if let item = menuItem {
                tolerating("삭제 누르기 중 UI 질의 시간 초과", Self.uiQueryTimeoutKeywords) { item.tap() }
                if waitUntil(timeout: 15, { rows.count < countBefore }) { return markDeleted(text) }
                print("[UI test] '삭제'를 눌렀는데 줄 수가 그대로예요 (\(attempt)번째): \(text)")
            } else {
                print("[UI test] 길게 눌러도 삭제 메뉴를 찾지 못했어요 (\(attempt)번째): \(text)")
                shot("delete-menu-missing-\(attempt)")
            }
            dismissContextMenuIfOpen()
        }
        if rows.count < countBefore { return markDeleted(text) }
        if required { XCTFail("삭제 메뉴가 나오지 않았어요 (2번 길게 누름): \(text)", file: file, line: line) }
        return false
    }

    private func markDeleted(_ text: String) -> Bool {
        if let index = pendingDeletions.firstIndex(of: text) { pendingDeletions.remove(at: index) }
        return true
    }

    /// 길게 누른 메뉴의 항목. iOS 버전에 따라 button 또는 menuItem 으로 보인다 → 둘 다 찾는다.
    private func waitForMenuItem(_ title: String, timeout: TimeInterval) -> XCUIElement? {
        let candidates: [(kind: String, element: XCUIElement)] = [
            ("button", app.buttons[title].firstMatch),
            ("menuItem", app.menuItems[title].firstMatch),
        ]
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            for candidate in candidates where candidate.element.exists {
                noteMenuElementKind(title, candidate.kind)
                return candidate.element
            }
            usleep(300_000)
        } while Date() < deadline
        return nil
    }

    /// 메뉴 항목이 어떤 종류로 잡혔는지 캡처 폴더 menu-elements.txt 에 남긴다 (screenshots 브랜치에서 확인).
    private func noteMenuElementKind(_ title: String, _ kind: String) {
        let key = "\(title):\(kind)"
        guard !Self.notedMenuKinds.contains(key) else { return }
        Self.notedMenuKinds.insert(key)
        print("[UI test] 길게 누른 메뉴 '\(title)' 는 \(kind) 로 보여요")
        guard let dir = ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"], !dir.isEmpty else { return }
        let file = URL(fileURLWithPath: dir, isDirectory: true).appendingPathComponent("menu-elements.txt")
        let entry = "\(title): \(kind) (\(name))\n"
        if let handle = try? FileHandle(forWritingTo: file) {
            handle.seekToEndOfFile()
            handle.write(Data(entry.utf8))
            try? handle.close()
        } else {
            try? Data(entry.utf8).write(to: file)
        }
    }
    private static var notedMenuKinds = Set<String>()

    /// 열려 있을 수 있는 길게 누른 메뉴를 닫는다. 맨 위 상태 막대 자리를 누른다
    /// (메뉴가 없으면 목록이 맨 위로 올라갈 뿐 기록·칩을 누르지 않는다).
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

    /// 조건이 참이 될 때까지 기다린다 (최소 15초).
    private func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if condition() { return true }
            usleep(300_000)
        } while Date() < deadline
        return condition()
    }

    // MARK: - 느린 러너 대비: 앱 실행 재시도 · 허용할 오류 · 남은 기록 정리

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

    /// 앱 실행. 시뮬레이터가 앱을 띄우지 못하면("process exited or crashed", 실행·종료 시간 초과)
    /// 앱을 끝내고 한 번 다시 실행한다. 두 번째 실패는 그대로 실패다.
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

    /// 테스트가 남긴 기록(줄에 들어 있는 글). 지우면 deleteRow 가 뺀다.
    private var pendingDeletions: [String] = []

    /// 테스트가 중간에 실패해도 남긴 기록을 치운다 (addTeardownBlock 에서 부른다).
    /// 앱을 다시 켜고 홈에서 하나씩 지운다. 한 줄당 2번까지 다시 시도하고, 끝내 못 지우면 실패로 남긴다.
    private func cleanUpPendingRecords() {
        guard !pendingDeletions.isEmpty else { return }
        let savedContinue = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = savedContinue }
        print("[UI test] 테스트가 남긴 기록 \(pendingDeletions.count)개를 치워요: \(pendingDeletions)")
        tolerating("정리 전 앱 종료", Self.launchFailureKeywords) { app.terminate() }
        launchApp()
        tapTab("홈")
        for text in pendingDeletions {
            scrollBackTo(element("home.todayCount"))
            guard scrollToRow(containing: text).waitForExistence(timeout: 5) else {
                print("[UI test] 치울 기록이 이미 없어요 (저장 전에 실패했을 수 있어요): \(text)")
                continue
            }
            var deleted = false
            for _ in 0..<2 where !deleted {
                scrollBackTo(element("home.todayCount"))
                deleted = deleteRow(containing: text, required: false)
            }
            if !deleted { XCTFail("테스트가 남긴 기록을 치우지 못했어요: \(text)") }
        }
    }

    /// "1위, 물 한 잔 마심, 4개" 처럼 읽히는 결산 Top 3 줄에서 그 문구의 개수 (줄이 없으면 0).
    private func rankingCount(of title: String, timeout: TimeInterval = 3) -> Int {
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "summary.ranking.row", title))
            .firstMatch
        guard row.waitForExistence(timeout: timeout) else { return 0 }
        return Int(row.label.components(separatedBy: ", ").last?.filter(\.isNumber) ?? "") ?? 0
    }

    /// 화면 아래에 있는 요소가 보일 때까지 화면을 올린다.
    @discardableResult
    private func scrollTo(_ target: XCUIElement, maxSwipes: Int = 6) -> XCUIElement {
        var swipes = 0
        while !(target.exists && target.isHittable) && swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        return target
    }

    /// 화면 위쪽(기간 선택 등)으로 돌아갈 때까지 화면을 내린다.
    @discardableResult
    private func scrollBackTo(_ target: XCUIElement, maxSwipes: Int = 6) -> XCUIElement {
        var swipes = 0
        while !(target.exists && target.isHittable) && swipes < maxSwipes {
            app.swipeDown()
            swipes += 1
        }
        return target
    }

    /// 요소의 글자가 바뀔 때까지 기다린다.
    private func waitForLabelChange(_ element: XCUIElement, from oldLabel: String, timeout: TimeInterval) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", oldLabel), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// 요소의 글자가 기대한 값이 될 때까지 기다린다.
    private func waitForLabel(_ element: XCUIElement, _ label: String, timeout: TimeInterval) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// "12월의 정원 · 민들레" → "민들레"
    private func flowerName(_ title: String) -> String {
        title.components(separatedBy: " · ").last ?? title
    }

    /// 목록이 화면 아래에 있으면 화면을 올려서 그 줄을 보이게 한다.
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

    private var recordingFailure = false

    /// 실패하면 그 순간의 화면과 실패 문구를 캡처 폴더에 남긴다 (CI 로그를 못 받을 때도 원인을 볼 수 있게).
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
