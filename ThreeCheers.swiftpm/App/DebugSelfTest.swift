import Foundation
import SwiftUI
import UIKit
import UserNotifications

#if DEBUG
/// GitHub Actions 에서 실제 iOS 시뮬레이터로 저장 기능을 점검하는 자체 테스트 (DEBUG 전용).
///
/// 실행 인자 `-runPersistenceSelfTest YES` 로 앱을 켜면:
/// 임시 폴더에 별도의 점검용 저장 파일을 만들어
/// 저장 → 저장소 다시 열기 → 읽기 → 수정 → 삭제 를 확인하고,
/// "SELFTEST PASS" 또는 "SELFTEST FAIL ..." 을 출력한 뒤 앱을 종료한다.
///
/// 사용자의 실제 저장 파일은 건드리지 않고, 점검용 파일은 끝나면 지운다.
///
/// 이어서 결산 집계(`PraiseStatistics`)와 "그때의 뿌듯" 규칙을 메모리 안의 점검용 기록으로 검사한다.
/// 점검용 기록은 화면에 나오지 않고 저장되지도 않는다.
enum DebugSelfTest {
    static func runIfRequested() {
        guard UserDefaults.standard.bool(forKey: "runPersistenceSelfTest") else { return }
        // ?? 를 길게 이으면 컴파일러가 타입을 늦게 계산하므로 목록으로 차례로 돌린다
        let checks: [() -> String?] = [
            persistenceRoundTrip, praiseEditChecks, statisticsChecks, pastPraiseChecks, quickChipChecks, customChipChecks, rankingChecks,
            calendarBadgeChecks, threeCheersChecks, themeContrastChecks, reminderChecks, gardenChecks, flowerSeedChecks, bouquetChecks, voiceChecks, widgetChecks, widgetOptionChecks,
            customCategoryChecks, appLockChecks,
        ]
        var failure: String?
        for check in checks {
            if let reason = check() {
                failure = reason
                break
            }
        }
        if let failure {
            print("SELFTEST FAIL \(failure)")
            exit(1)
        }
        print("SELFTEST PASS")
        exit(0)
    }

    /// 실패하면 이유를, 성공하면 nil 을 돌려준다.
    private static func persistenceRoundTrip() -> String? {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("selftest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }

        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let storeURL = folder.appendingPathComponent("SelfTest.store")
            let entry = PraiseEntry(content: "점검용 기록", category: .rest, source: .text)

            // 1) 저장하고 저장소를 닫는다
            do {
                let repository = try SwiftDataPraiseRepository(storeURL: storeURL)
                guard repository.isPersistent else { return "repository is not persistent" }
                try repository.insert(entry)
            }

            // 2) 저장소를 새로 열어 읽는다 (앱을 다시 켠 것과 같은 상황)
            let reopened = try SwiftDataPraiseRepository(storeURL: storeURL)
            let loaded = try reopened.fetchAll()
            guard loaded.count == 1, let first = loaded.first else { return "expected 1 entry, got \(loaded.count)" }
            guard first.id == entry.id,
                  first.content == entry.content,
                  first.category == .rest,
                  first.source == .text
            else { return "loaded entry does not match: \(first)" }

            // 3) 수정
            var edited = first
            edited.content = "수정된 점검용 기록"
            edited.updatedAt = Date()
            try reopened.update(edited)
            guard try reopened.fetchAll().first?.content == edited.content else { return "update not saved" }

            // 4) 삭제
            try reopened.delete(id: entry.id)
            guard try reopened.fetchAll().isEmpty else { return "delete not saved" }

            return nil
        } catch {
            return "error: \(error)"
        }
    }

    // MARK: - 기록 수정 (길게 누르기 → 수정)

    /// 글·음성 기록을 고치면 내용·카테고리만 바뀌고 기록 방식·남긴 시각·음성 원문은 그대로인지,
    /// 빈 내용은 거절하는지, SwiftData 에 남아 저장소를 다시 열어도 고친 내용인지 확인한다.
    private static func praiseEditChecks() -> String? {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("selftest-edit-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        func sameMoment(_ a: Date, _ b: Date) -> Bool { abs(a.timeIntervalSince(b)) < 0.001 }

        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let storeURL = folder.appendingPathComponent("EditSelfTest.store")
            let twoHoursAgo = Date.now.addingTimeInterval(-2 * 60 * 60)
            let voice = PraiseEntry(content: "점검 음성 기록", category: .rest, source: .voice,
                                    transcript: "점검 음성 원문", createdAt: twoHoursAgo)
            let text = PraiseEntry(content: "점검 글 기록", category: nil, source: .text,
                                   createdAt: twoHoursAgo.addingTimeInterval(60))

            let store: PraiseStore
            do {
                let repository = try SwiftDataPraiseRepository(storeURL: storeURL)
                try repository.insert(voice)
                try repository.insert(text)
                store = PraiseStore(repository: repository, calendar: calendar)
            }

            // 1) 음성 기록: 내용(앞뒤 공백은 지움)·카테고리만 바뀐다
            guard store.update(voice, content: "  고친 음성 기록  ", category: .growth) else {
                return "edit: voice update failed \(store.errorMessage ?? "")"
            }
            guard store.entries.count == 2,
                  let v = store.entries.first(where: { $0.id == voice.id })
            else { return "edit: entry count changed \(store.entries.count)" }
            guard v.content == "고친 음성 기록", v.category == .growth else { return "edit: voice content/category \(v)" }
            guard v.source == .voice, v.transcript == "점검 음성 원문", sameMoment(v.createdAt, twoHoursAgo) else {
                return "edit: voice source/transcript/createdAt changed \(v)"
            }
            guard v.updatedAt > v.createdAt else { return "edit: updatedAt not moved" }

            // 2) 글 기록: 카테고리를 새로 고르고, 다시 없앨 수 있다
            guard store.update(text, content: "고친 글 기록", category: .kindness) else { return "edit: text update failed" }
            guard let t1 = store.entries.first(where: { $0.id == text.id }),
                  t1.content == "고친 글 기록", t1.category == .kindness, t1.source == .text
            else { return "edit: text update not applied" }
            guard store.update(t1, content: t1.content, category: nil),
                  store.entries.first(where: { $0.id == text.id })?.category == nil
            else { return "edit: category not cleared" }

            // 3) 빈 내용은 거절하고 원래 기록을 그대로 둔다 (취소와 같은 결과)
            if store.update(text, content: "  \n ", category: .rest) { return "edit: accepted empty content" }
            guard let t2 = store.entries.first(where: { $0.id == text.id }),
                  t2.content == "고친 글 기록", t2.category == nil
            else { return "edit: empty update changed the entry" }

            // 4) 최대 길이를 넘으면 잘라서 저장한다
            guard store.update(text, content: String(repeating: "가", count: PraiseEntry.maxContentLength + 20), category: nil),
                  store.entries.first(where: { $0.id == text.id })?.content.count == PraiseEntry.maxContentLength
            else { return "edit: long content not trimmed" }

            // 5) 저장소를 다시 열어도 고친 내용이 남아 있다 (앱을 다시 켠 것과 같다)
            let reopened = try SwiftDataPraiseRepository(storeURL: storeURL)
            guard let saved = try reopened.fetchAll().first(where: { $0.id == voice.id }),
                  saved.content == "고친 음성 기록", saved.category == .growth, saved.source == .voice,
                  saved.transcript == "점검 음성 원문", sameMoment(saved.createdAt, twoHoursAgo)
            else { return "edit: voice edit not persisted" }

            // 6) 없는 기록은 고치지 않고 오류 문구를 남긴다
            store.errorMessage = nil
            if store.update(PraiseEntry(content: "없는 기록"), content: "고침", category: nil) { return "edit: updated a missing entry" }
            guard store.errorMessage != nil else { return "edit: missing entry gave no message" }
            guard store.entries.count == 2 else { return "edit: missing update changed entries" }

            print("SELFTEST praiseEdit ok")
            return nil
        } catch {
            return "edit: error \(error)"
        }
    }

    // MARK: - 결산 집계

    private static let calendar = Calendar.praise

    private static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private static func statisticsChecks() -> String? {
        let entries = [
            PraiseEntry(content: "점검 1", category: .effort, createdAt: date(2025, 3, 1, 9)),     // 토 · 오전
            PraiseEntry(content: "점검 2", category: .effort, createdAt: date(2025, 3, 2, 20)),    // 일 · 저녁
            PraiseEntry(content: "점검 3", category: .rest, createdAt: date(2025, 3, 3, 20, 30)),  // 월 · 저녁
            PraiseEntry(content: "점검 4", category: nil, createdAt: date(2025, 3, 3, 23)),        // 월 · 밤
            PraiseEntry(content: "점검 5", category: .kindness, createdAt: date(2025, 5, 10, 13)), // 토 · 오후
            PraiseEntry(content: "기간 밖", createdAt: date(2024, 12, 31, 23, 59)),
            PraiseEntry(content: "기간 끝 경계", createdAt: date(2026, 1, 1, 0)),
        ]

        guard let year = SummaryPeriod.year.interval(offset: 0, calendar: calendar, now: date(2025, 6, 1)) else {
            return "stats: no year interval"
        }
        let stats = PraiseStatistics(entries: entries, interval: year, granularity: .month,
                                     calendar: calendar, now: date(2026, 12, 16))
        let checks: [(String, Bool)] = [
            ("total \(stats.total)", stats.total == 5),
            ("recordedDays \(stats.recordedDays)", stats.recordedDays == 4),
            ("longestStreak \(stats.longestStreak)", stats.longestStreak == 3),
            ("buckets \(stats.buckets.count)", stats.buckets.count == 12),
            ("busiest \(String(describing: stats.busiestBucket))",
             stats.busiestBucket?.count == 4 && calendar.component(.month, from: stats.busiestBucket!.start) == 3),
            ("categories \(stats.categories.map(\.label))", stats.categories.map(\.label) == ["노력", "친절", "쉼", "미분류"]),
            ("weekdays \(stats.weekdayCounts)", stats.weekdayCounts == [1, 2, 0, 0, 0, 0, 2]),
            ("topWeekday \(String(describing: stats.topWeekdayIndex))", stats.topWeekdayIndex == 1),
            ("times \(stats.timeOfDayCounts)", stats.timeOfDayCounts == [0, 1, 1, 2, 1]),
            ("topTime", stats.topTimeOfDay == .evening),
            ("elapsedDays \(stats.elapsedDays)", stats.elapsedDays == 365),
            ("firstEntry", stats.firstEntry?.content == "점검 1"),
        ]
        if let failed = checks.first(where: { !$0.1 }) { return "stats(year): \(failed.0)" }

        // 주간: 2025-03-02(일) ~ 03-08(토)
        guard let week = SummaryPeriod.week.interval(offset: 0, calendar: calendar, now: date(2025, 3, 3)) else {
            return "stats: no week interval"
        }
        let weekStats = PraiseStatistics(entries: entries, interval: week, granularity: .day,
                                         calendar: calendar, now: date(2025, 3, 4))
        let weekChecks: [(String, Bool)] = [
            ("week start", calendar.isDate(week.start, inSameDayAs: date(2025, 3, 2))),
            ("week total \(weekStats.total)", weekStats.total == 3),
            ("week buckets \(weekStats.buckets.count)", weekStats.buckets.count == 7),
            ("week streak \(weekStats.longestStreak)", weekStats.longestStreak == 2),
            ("week elapsed \(weekStats.elapsedDays)", weekStats.elapsedDays == 3),
        ]
        if let failed = weekChecks.first(where: { !$0.1 }) { return "stats(week): \(failed.0)" }

        print("SELFTEST stats ok")
        return nil
    }

    // MARK: - 그때의 뿌듯

    private static func pastPraiseChecks() -> String? {
        do {
            func makeStore(pastCount: Int, todayCount: Int) throws -> PraiseStore {
                let repository = InMemoryPraiseRepository()
                for index in 0..<pastCount {
                    let day = calendar.date(byAdding: .day, value: -(index + 1), to: .now)!
                    try repository.insert(PraiseEntry(content: "점검 예전 \(index)", createdAt: day))
                }
                for index in 0..<todayCount {
                    try repository.insert(PraiseEntry(content: "점검 오늘 \(index)"))
                }
                return PraiseStore(repository: repository, calendar: calendar)
            }

            // 29개면 보여 주지 않는다
            if try makeStore(pastCount: 29, todayCount: 0).pastPraise != nil { return "past: shown with 29 entries" }

            // 오늘 기록 포함 30개 이상이면 예전 기록 하나를 고른다 (오늘 기록은 고르지 않음)
            for _ in 0..<20 {
                let store = try makeStore(pastCount: 29, todayCount: 1)
                guard let shown = store.pastPraise else { return "past: not shown with 30 entries" }
                if calendar.isDateInToday(shown.createdAt) { return "past: picked today's entry" }
            }

            // 보여 주던 기록을 지우면 남은 기록에서 다시 고르고, 30개 미만이 되면 숨긴다
            let store = try makeStore(pastCount: 31, todayCount: 0)
            guard let first = store.pastPraise else { return "past: not shown with 31 entries" }
            store.delete(first)
            guard let second = store.pastPraise, second.id != first.id else { return "past: not re-picked after delete" }
            store.delete(second)
            if store.pastPraise != nil { return "past: still shown with 29 entries" }

            print("SELFTEST pastPraise ok")
            return nil
        } catch {
            return "past: error \(error)"
        }
    }

    // MARK: - 빠른 뿌듯 칩

    private static func quickChipChecks() -> String? {
        let repository = InMemoryPraiseRepository()
        let store = PraiseStore(repository: repository, calendar: calendar)
        guard let water = QuickPraiseChip.builtIn(id: "water") else { return "chip: water chip missing" }
        guard let rest = QuickPraiseChip.builtIn(id: "rest") else { return "chip: rest chip missing" }

        // 탭 한 번 = 기록 1개 (두 번 누르면 2개)
        guard store.add(water), store.add(water), store.add(rest) else { return "chip: add failed" }
        guard store.todayEntries.count == 3 else { return "chip: today count \(store.todayEntries.count)" }

        let waterEntries = store.todayEntries.filter { $0.content == water.title }
        guard waterEntries.count == 2 else { return "chip: repeated tap \(waterEntries.count)" }
        guard waterEntries.allSatisfy({ $0.category == water.category }) else { return "chip: category mismatch" }
        guard store.todayEntries.allSatisfy({ $0.source == .quick }) else { return "chip: source not quick" }
        guard store.todayEntries.allSatisfy({ !$0.content.isEmpty }) else { return "chip: empty content" }

        print("SELFTEST quickChip ok")
        return nil
    }

    // MARK: - 가장 많이 한 뿌듯 Top 3

    private static func rankingChecks() -> String? {
        let entries = [
            PraiseEntry(content: "물 한 잔 마심", category: .selfCare, createdAt: date(2025, 3, 1, 9)),
            PraiseEntry(content: " 물 한 잔 마심 ", category: .selfCare, createdAt: date(2025, 3, 2, 9)),
            PraiseEntry(content: "제때  쉼", category: .rest, createdAt: date(2025, 3, 3, 9)),
            PraiseEntry(content: "제때 쉼", category: .rest, createdAt: date(2025, 3, 4, 9)),
            PraiseEntry(content: "제때 쉼", category: .rest, createdAt: date(2025, 3, 5, 20)),
            PraiseEntry(content: "운동·산책함", category: .effort, createdAt: date(2025, 3, 6, 9)),
            PraiseEntry(content: "   ", category: nil, createdAt: date(2025, 3, 7, 9)),   // 빈 내용은 순위에서 뺀다
        ]

        let top = PraiseRanking.top(3, from: entries)
        guard top.count == 3 else { return "ranking: \(top.count) items" }
        guard top[0].title == "제때 쉼", top[0].count == 3 else { return "ranking: first \(top[0].title) \(top[0].count)" }
        guard top[0].category == .rest else { return "ranking: first category \(String(describing: top[0].category))" }
        guard top[1].title == "물 한 잔 마심", top[1].count == 2 else { return "ranking: second \(top[1].title) \(top[1].count)" }
        guard top[2].title == "운동·산책함", top[2].count == 1 else { return "ranking: third \(top[2].title) \(top[2].count)" }

        // 개수가 같으면 최근에 남긴 것이 앞
        let tie = PraiseRanking.top(2, from: [
            PraiseEntry(content: "가", createdAt: date(2025, 3, 1, 9)),
            PraiseEntry(content: "나", createdAt: date(2025, 3, 2, 9)),
        ])
        guard tie.map(\.title) == ["나", "가"] else { return "ranking: tie order \(tie.map(\.title))" }

        // 기간 안 기록이 없으면 빈 순위
        guard PraiseRanking.top(3, from: []).isEmpty else { return "ranking: not empty for no entries" }

        // 기본 빠른 칩: 한국어·영어로 남긴 기록을 같은 칩으로 합쳐 세고 지금 언어 문구로 보여 준다.
        // 직접 쓴 글은 번역하지 않는다 (지금 언어의 칩 문구와 똑같지 않으면 따로 센다).
        let english = L10n.allTranslations(of: "물 한 잔 마심").subtracting(["물 한 잔 마심"]).first
        if let english, L10n.isKorean {
            let water = L10n.lookup("물 한 잔 마심")
            let mixed = PraiseRanking.top(3, from: [
                PraiseEntry(content: "물 한 잔 마심", source: .quick, createdAt: date(2025, 3, 1, 9)),
                PraiseEntry(content: english, source: .quick, createdAt: date(2025, 3, 2, 9)),
                PraiseEntry(content: "물 한 잔 마심", source: .quick, createdAt: date(2025, 3, 3, 9)),
                // 한국어 화면에서 영어로 직접 쓴 같은 글자 → 번역하지 않고 따로
                PraiseEntry(content: english, source: .text, createdAt: date(2025, 3, 4, 9)),
            ])
            guard mixed.first?.title == water, mixed.first?.count == 3 else {
                return "ranking: built-in chip not merged across languages \(mixed.map { "\($0.title)×\($0.count)" })"
            }
            guard mixed.count == 2 else { return "ranking: free text merged into chip \(mixed.map(\.title))" }
            let quick = PraiseEntry(content: english, source: .quick)
            guard quick.displayContent == water, quick.builtInChipID == "water" else {
                return "ranking: chip display \(quick.displayContent)"
            }
            let typed = PraiseEntry(content: english, source: .text)
            guard typed.displayContent == english, typed.builtInChipID == nil else {
                return "ranking: free text was translated \(typed.displayContent)"
            }
            // 위젯 요약: 기본 칩 줄은 지금 언어로, 직접 쓴 글은 그대로
            let now = Date()
            let widget = WidgetSnapshot.empty(themeRaw: "lilac", now: now)
                .recording(content: english, chipID: "water", at: now)
                .recording(content: english, at: now)
            guard widget.todayLines == [english, water], widget.todayChipIDs == ["", "water"] else {
                return "ranking: widget lines \(widget.todayLines) \(widget.todayChipIDs)"
            }
        } else if english == nil {
            return "ranking: no English translation for built-in chip (en.lproj missing?)"
        }

        print("SELFTEST ranking ok")
        return nil
    }

    // MARK: - 캘린더 배지

    private static func calendarBadgeChecks() -> String? {
        let cases: [(Int, DayBadgeLevel)] = [(0, .none), (1, .one), (2, .two), (3, .many), (7, .many)]
        for item in cases {
            let level = DayBadgeLevel(count: item.0)
            guard level == item.1 else { return "badge: \(item.0) → \(level)" }
        }
        guard !DayBadgeLevel(count: 0).hasBadge, DayBadgeLevel(count: 3).hasBadge else { return "badge: hasBadge" }
        print("SELFTEST calendarBadge ok")
        return nil
    }

    // MARK: - 하루 3칸 (오늘의 뿌듯 3칸 · 축하 · 꽃 단계)

    private static func threeCheersChecks() -> String? {
        let cal = Calendar.praise
        func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            cal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
        }

        // 1) 0·1·2·3·4개일 때 칸 수·카운터·덧붙이는 글
        let counters = (0...5).map { (DailyCheerGoal.filled($0), DailyCheerGoal.counterText($0), DailyCheerGoal.extraText($0)) }
        let counterChecks: [(String, Bool)] = [
            ("filled \(counters.map(\.0))", counters.map(\.0) == [0, 1, 2, 3, 3, 3]),
            ("counter \(counters.map(\.1))", counters.map(\.1) == ["0/3", "1/3", "2/3", "3/3", "3/3", "3/3"]),
            ("extra", counters[0].2 == nil && counters[3].2 == nil && counters[4].2 == "오늘 4개" && counters[5].2 == "오늘 5개"),
            ("negative", DailyCheerGoal.filled(-1) == 0),
            ("complete", !DailyCheerGoal.isComplete(2) && DailyCheerGoal.isComplete(3) && DailyCheerGoal.isComplete(4)),
            ("a11y 2", DailyCheerGoal.counterAccessibilityValue(2) == "3칸 중 2칸 채웠어요"),
            ("a11y 4", DailyCheerGoal.counterAccessibilityValue(4) == "3칸 모두 채웠어요, 오늘 4개"),
            ("hints differ", Set((0...3).map(DailyCheerGoal.hint)).count == 4 && DailyCheerGoal.hint(3) == DailyCheerGoal.hint(7)),
        ]
        if let failed = counterChecks.first(where: { !$0.1 }) { return "threeCheers counter: \(failed.0)" }

        // 2) 칸 채우기: 남긴 순서(오래된 것부터) 왼쪽부터, 4개째는 칸에 들어가지 않는다
        let first = PraiseEntry(content: "점검 첫째", category: .rest, createdAt: at(16, 8))
        let second = PraiseEntry(content: "점검 둘째", createdAt: at(16, 12))
        let third = PraiseEntry(content: "점검 셋째", category: .effort, createdAt: at(16, 18))
        let fourth = PraiseEntry(content: "점검 넷째", createdAt: at(16, 22))
        let newestFirst = [fourth, third, second, first]   // PraiseStore.todayEntries 와 같은 순서 (최근 먼저)
        let slotChecks: [(String, Bool)] = [
            ("empty", DailyCheerGoal.slotEntries([]).count == 3 && DailyCheerGoal.slotEntries([]).allSatisfy { $0 == nil }),
            ("one", DailyCheerGoal.slotEntries([first]).map { $0?.id } == [first.id, nil, nil]),
            ("two ordered", DailyCheerGoal.slotEntries([second, first]).map { $0?.id } == [first.id, second.id, nil]),
            ("three", DailyCheerGoal.slotEntries([third, second, first]).map { $0?.id } == [first.id, second.id, third.id]),
            ("four keeps first three", DailyCheerGoal.slotEntries(newestFirst).map { $0?.id } == [first.id, second.id, third.id]),
            ("slot label", DailyCheerGoal.slotAccessibilityLabel(index: 0, content: "점검 첫째") == "오늘의 칭찬 1번째: 점검 첫째"),
            ("slot label 3", DailyCheerGoal.slotAccessibilityLabel(index: 2, content: "점검 셋째") == "오늘의 칭찬 3번째: 점검 셋째"),
            ("empty label", DailyCheerGoal.slotAccessibilityLabel(index: 1, content: nil) == "빈 칸"),
        ]
        if let failed = slotChecks.first(where: { !$0.1 }) { return "threeCheers slots: \(failed.0)" }

        // 3) 하루 한 번 축하: 2 → 3 이 되는 날 한 번, 같은 날 다시 열면 없음, 다음 날 다시
        let today = DailyCheerGoal.dayKey(at(16, 21), calendar: cal)
        let yesterday = DailyCheerGoal.dayKey(at(15, 23, 59), calendar: cal)
        let celebrateChecks: [(String, Bool)] = [
            ("day key \(today)", today == "2026-12-16" && DailyCheerGoal.dayKey(at(16, 0), calendar: cal) == today),
            ("2 no", !DailyCheerGoal.shouldCelebrate(count: 2, lastCelebratedDay: "", today: today)),
            ("3 first time", DailyCheerGoal.shouldCelebrate(count: 3, lastCelebratedDay: "", today: today)),
            ("3 after yesterday", DailyCheerGoal.shouldCelebrate(count: 3, lastCelebratedDay: yesterday, today: today)),
            ("3 again same day", !DailyCheerGoal.shouldCelebrate(count: 3, lastCelebratedDay: today, today: today)),
            ("4 again same day", !DailyCheerGoal.shouldCelebrate(count: 4, lastCelebratedDay: today, today: today)),
            ("key name", DailyCheerGoal.celebratedDayKey == "lastThreeCheersCelebratedDay"),
        ]
        if let failed = celebrateChecks.first(where: { !$0.1 }) { return "threeCheers celebrate: \(failed.0)" }

        // 4) 축하 문구: 다섯 가지, 같은 날은 같은 문구, 닷새 동안 모두 한 번씩, 꽃 이름 + 이/가
        let messages = DailyCheerGoal.celebrationMessages(flowerName: "해바라기")
        let fiveDays = (12...16).map { DailyCheerGoal.celebrationMessage(flowerName: "해바라기", date: at($0, 12), calendar: cal) }
        let messageChecks: [(String, Bool)] = [
            ("five", messages.count == 5 && Set(messages).count == 5),
            ("flower", messages[0] == "오늘도 나를 세 번 칭찬했어요. 해바라기가 활짝 피었어요."),
            ("particle 이", DailyCheerGoal.celebrationMessages(flowerName: "벚꽃")[0].contains("벚꽃이 활짝")),
            ("particle 동백", DailyCheerGoal.subjectParticle("동백") == "이" && DailyCheerGoal.subjectParticle("장미") == "가"),
            ("same day", DailyCheerGoal.celebrationMessage(flowerName: "해바라기", date: at(16, 8), calendar: cal)
                == DailyCheerGoal.celebrationMessage(flowerName: "해바라기", date: at(16, 23), calendar: cal)),
            ("rotates \(Set(fiveDays).count)", Set(fiveDays).count == 5),
            ("haeyo", messages.allSatisfy { $0.hasSuffix("요.") }),
        ]
        if let failed = messageChecks.first(where: { !$0.1 }) { return "threeCheers message: \(failed.0)" }

        // 5) 꽃 단계와 같은 리듬: 범례 0 흙 · 1 봉오리 · 2 반쯤 · 3 활짝 = GardenBloom = DayBadgeLevel, 4개 이상도 활짝
        let rhythmChecks: [(String, Bool)] = [
            ("legend \(DailyCheerGoal.stageLegendLine)", DailyCheerGoal.stageLegendLine == "0 흙 · 1 봉오리 · 2 반쯤 · 3 활짝"),
            ("bloom", DailyCheerGoal.stageLegend.allSatisfy { GardenBloom(count: $0.count).rawValue == $0.count }),
            ("badge", (0...3).allSatisfy { DayBadgeLevel(count: $0).rawValue == DailyCheerGoal.filled($0) }),
            ("four full", GardenBloom(count: 4) == .full && DayBadgeLevel(count: 4) == .many
                && GardenBloom(count: 4).rawValue == DailyCheerGoal.filled(4)),
            ("look full", GardenPlantLook(count: 3).bloom == .full && GardenPlantLook(count: 4).companions == 1),
            ("widget goal", PpudutLockRectangularView.dailyGoal == DailyCheerGoal.target),
            ("widget cheer", WidgetSnapshot.cheer(todayCount: 3) == WidgetSnapshot.cheer(todayCount: 5)
                && WidgetSnapshot.cheer(todayCount: 2) != WidgetSnapshot.cheer(todayCount: 3)),
        ]
        if let failed = rhythmChecks.first(where: { !$0.1 }) { return "threeCheers rhythm: \(failed.0)" }

        print("SELFTEST threeCheers ok")
        return nil
    }

    /// 5색 테마 모두에서 3칸 카드·축하 카드 글자가 바탕과 충분히 구분되는지 (WCAG 대비 4.5:1 이상).
    /// 앱은 라이트 모드 고정이라 라이트 팔레트로 계산한다. (잠금 화면·다크 위젯은 시스템이 색을 칠한다)
    private static func themeContrastChecks() -> String? {
        func luminance(_ color: Color) -> Double? {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            guard UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a) else { return nil }
            func channel(_ v: CGFloat) -> Double {
                let v = Double(v)
                return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
        }
        func contrast(_ a: Color, _ b: Color) -> Double {
            guard let la = luminance(a), let lb = luminance(b) else { return 0 }
            return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
        }
        let ink = TCColor.ink
        for theme in AppTheme.allCases {
            let p = theme.palette
            let pairs: [(String, Double)] = [
                ("빈 칸 + / 글자 (accent · surfaceMuted)", contrast(p.accent, p.surfaceMuted)),
                ("채운 칸 내용 (ink · accentSoft)", contrast(ink, p.accentSoft)),
                ("채운 칸 번호 (surface · accent)", contrast(p.surface, p.accent)),
                ("카운터 숫자 (accent · surface)", contrast(p.accent, p.surface)),
                ("축하 카드 제목 (accent · accentSoft)", contrast(p.accent, p.accentSoft)),
                ("축하 카드 문구 (ink · accentSoft)", contrast(ink, p.accentSoft)),
            ]
            if let low = pairs.first(where: { $0.1 < 4.5 }) {
                return "contrast \(theme.rawValue) \(low.0) \(String(format: "%.2f", low.1))"
            }
            // 테두리는 글자가 아니라 장식이라 바탕과 구분만 되면 된다
            if contrast(p.cardBorder, p.surfaceMuted) < 1.2 || contrast(p.accentMid, p.accentSoft) < 1.5 {
                return "contrast \(theme.rawValue) slot border"
            }
        }
        print("SELFTEST themeContrast ok")
        return nil
    }

    // MARK: - 기록 알림

    private static func reminderChecks() -> String? {
        guard ReminderTime.defaultHour == 21, ReminderTime.defaultMinute == 30 else {
            return "reminder: default time"
        }

        let text = ReminderTime.text(hour: 21, minute: 30)
        guard text.contains("9"), text.contains("30") else { return "reminder: time text \(text)" }

        // 매일 밤 9시 30분에 울리는 반복 알림인지 트리거 계산으로 확인 (알림을 실제로 보내지 않음)
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: ReminderTime.dateComponents(hour: 21, minute: 30),
            repeats: true
        )
        guard trigger.repeats else { return "reminder: trigger does not repeat" }
        guard let next = trigger.nextTriggerDate() else { return "reminder: no next trigger date" }
        let components = calendar.dateComponents([.hour, .minute], from: next)
        guard components.hour == 21, components.minute == 30 else { return "reminder: next \(next)" }
        guard next > .now else { return "reminder: next is in the past \(next)" }

        // 저장 값이 없는 새 저장소에서는 꺼진 상태 + 기본 시간(밤 9시 30분)으로 시작해야 한다
        let suiteName = "ppudut.selftest.reminder"
        guard let suite = UserDefaults(suiteName: suiteName) else { return "reminder: no test suite" }
        suite.removePersistentDomain(forName: suiteName)
        defer { suite.removePersistentDomain(forName: suiteName) }
        let fake = FakeReminderScheduler()
        let settings = ReminderSettings(scheduler: fake, defaults: suite)
        guard !settings.isEnabled else { return "reminder: default is enabled" }
        guard settings.hour == 21, settings.minute == 30 else {
            return "reminder: default \(settings.hour):\(settings.minute)"
        }
        guard !settings.timeText.isEmpty else { return "reminder: empty time text" }

        // 켜기 · 끄기 · 시간 바꾸기 · 다시 열기: 가짜 알림 창구에 실제로 무엇이 예약되는지 본다 (알림은 보내지 않음)
        let flow = runOnMain { () async -> String? in
            func slot() -> String {
                guard fake.requests.count == 1, let request = fake.requests.first,
                      request.identifier == ReminderSettings.requestIdentifier,
                      let trigger = request.trigger as? UNCalendarNotificationTrigger, trigger.repeats,
                      let hour = trigger.dateComponents.hour, let minute = trigger.dateComponents.minute
                else { return "예약 \(fake.requests.count)개" }
                return String(format: "%02d:%02d", hour, minute)
            }
            fake.status = .notDetermined
            fake.grantsOnRequest = true

            // 1) 켜면 권한을 묻고(처음) 밤 9시 30분으로 예약
            await settings.setEnabled(true)
            if !settings.isEnabled || fake.authorizationRequests != 1 { return "on: enabled \(settings.isEnabled) asked \(fake.authorizationRequests)" }
            if slot() != "21:30" { return "on: \(slot())" }
            if settings.scheduledTimeText != ReminderTime.text(hour: 21, minute: 30) { return "on: status \(settings.scheduledTimeText ?? "nil")" }
            fake.status = .authorized

            // 2) 시간을 바꾸면 바로 그 시간으로 다시 예약 (예약은 늘 하나)
            await settings.setTime(hour: 8, minute: 0)
            if slot() != "08:00" { return "time 8:00: \(slot())" }
            await settings.setTime(hour: 22, minute: 30)
            if slot() != "22:30" { return "time 22:30: \(slot())" }
            if settings.scheduledTimeText != ReminderTime.text(hour: 22, minute: 30) { return "time status" }

            // 3) 앱을 다시 켠 것처럼 새로 읽으면 켜짐 + 22:30 그대로, 예약도 22:30
            let reopened = ReminderSettings(scheduler: fake, defaults: suite)
            if !reopened.isEnabled || reopened.hour != 22 || reopened.minute != 30 { return "reopen on: \(reopened.isEnabled) \(reopened.hour):\(reopened.minute)" }
            await reopened.activateOnLaunch()
            if slot() != "22:30" { return "reopen schedule: \(slot())" }

            // 4) 끄면 예약을 바로 지운다
            await reopened.setEnabled(false)
            if !fake.requests.isEmpty || reopened.isEnabled || reopened.scheduledTimeText != nil { return "off: \(fake.requests.count)" }

            // 5) 꺼 둔 채 시간을 바꾸면 저장만 하고 예약하지 않는다
            await reopened.setTime(hour: 7, minute: 15)
            if !fake.requests.isEmpty { return "off time scheduled" }

            // 6) 다시 열어도 꺼짐 + 7:15, 켜 둔 적 없는 예약이 남아 있으면 지운다
            fake.requests = [ReminderSettings.makeRequest(hour: 9, minute: 0)]
            let reopenedOff = ReminderSettings(scheduler: fake, defaults: suite)
            if reopenedOff.isEnabled || reopenedOff.hour != 7 || reopenedOff.minute != 15 { return "reopen off: \(reopenedOff.hour):\(reopenedOff.minute)" }
            await reopenedOff.activateOnLaunch()
            if !fake.requests.isEmpty { return "reopen off: stale request" }

            // 7) 다시 켜면 저장된 7:15 로 예약 (이미 허용 → 다시 묻지 않음)
            await reopenedOff.setEnabled(true)
            if slot() != "07:15" || fake.authorizationRequests != 1 { return "on again: \(slot()) asked \(fake.authorizationRequests)" }

            // 8) 권한이 거부되면 켜지지 않고 예약도 없다 + 안내
            await reopenedOff.setEnabled(false)
            fake.status = .denied
            await reopenedOff.setEnabled(true)
            if reopenedOff.isEnabled || !fake.requests.isEmpty || reopenedOff.warning == nil { return "denied" }
            if ReminderSettings(scheduler: fake, defaults: suite).isEnabled { return "denied persisted on" }
            return nil
        }
        if let flow { return "reminder: \(flow)" }

        print("SELFTEST reminder ok")
        return nil
    }

    /// 메인 스레드에서 async 점검을 끝까지 돌린다 (자체 점검은 앱 시작 전에 동기적으로 돈다).
    private static func runOnMain(_ body: @escaping @MainActor () async -> String?) -> String? {
        final class Box { var done = false; var value: String? }
        let box = Box()
        Task { @MainActor in
            box.value = await body()
            box.done = true
        }
        let deadline = Date().addingTimeInterval(20)
        while !box.done && Date() < deadline {
            RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(0.02))
        }
        return box.done ? box.value : "timeout"
    }

    // MARK: - 한 달 뿌듯 정원

    private static func gardenChecks() -> String? {
        let cal = Calendar.praise
        func day(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
            cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }

        // 1) 12달 연속 모두 다른 꽃 (여러 해에 걸쳐)
        for year in 2000...2100 {
            let flowers = (1...12).map { PraiseGarden.flower(for: day(year, $0, 15), calendar: cal) }
            if Set(flowers).count != 12 { return "garden: \(year) has repeated flowers \(flowers)" }
            // 해가 바뀌는 12월 → 1월도 달라야 한다
            if PraiseGarden.flower(for: day(year, 12, 1), calendar: cal) == PraiseGarden.flower(for: day(year + 1, 1, 1), calendar: cal) {
                return "garden: \(year)-12 and \(year + 1)-01 have the same flower"
            }
        }

        // 2) 같은 달은 늘 같은 꽃 (같은 날 두 번, 같은 달 다른 날, 고정 값)
        let december = day(2026, 12, 16)
        if PraiseGarden.flower(for: december, calendar: cal) != PraiseGarden.flower(for: december, calendar: cal) { return "garden: same date differs" }
        if PraiseGarden.flower(for: day(2026, 12, 1, 0), calendar: cal) != PraiseGarden.flower(for: day(2026, 12, 31, 23), calendar: cal) { return "garden: same month differs" }
        // 앱을 다시 켜도·기기를 바꿔도 같은 값이 나오는지 고정 값으로 확인 ((연×7 + 월-1) mod 12)
        if PraiseGarden.flower(for: day(2026, 1, 1), calendar: cal) != .carnation { return "garden: 2026-01 is not carnation" }
        if PraiseGarden.flower(for: day(2026, 11, 1), calendar: cal) != .rose { return "garden: 2026-11 is not rose" }
        if PraiseGarden.flower(for: day(2027, 1, 1), calendar: cal) != .cosmos { return "garden: 2027-01 is not cosmos" }
        // 24종 이름이 모두 다르고, 처음 12종은 지침 순서(벚꽃 … 동백)를 지킨다
        let labels = GardenFlower.allCases.map(\.label)
        if labels != ["벚꽃", "튤립", "해바라기", "데이지", "라벤더", "코스모스", "수국", "백일홍", "장미", "민들레", "카네이션", "동백",
                      "프리지아", "물망초", "은방울꽃", "목련", "안개꽃", "개나리", "아네모네", "작약", "연꽃", "나팔꽃", "매화", "유채꽃"] {
            return "garden: flower order \(labels)"
        }
        if Set(labels).count != 24 || GardenFlower.classic.count != 12 { return "garden: 24 flowers" }
        // 24종 색 묶음(꽃잎·그늘·꽃심)이 서로 다르다 (같은 테마에서)
        let petalColors = Set(GardenFlower.allCases.map { flower -> String in
            let paint = TCFlowerPalette.paint(for: flower, theme: .lilac)
            return "\(paint.petal) \(paint.petalShade) \(paint.center)"
        })
        if petalColors.count < 23 { return "garden: flower colors \(petalColors.count)" }
        if PraiseGarden.flower(for: december, calendar: cal) != .dandelion { return "garden: 2026-12 is not dandelion" }

        // 3) 해가 바뀌면 같은 1월이라도 다른 꽃
        if PraiseGarden.flower(for: day(2026, 1, 10), calendar: cal) == PraiseGarden.flower(for: day(2027, 1, 10), calendar: cal) {
            return "garden: 2026-01 and 2027-01 have the same flower"
        }

        // 4) 칸 계산: 2026년 12월 (1일 화요일, 일요일 시작) → 빈칸 2 + 31일 = 33 → 35칸
        let entries = [
            PraiseEntry(content: "점검 12/1", createdAt: day(2026, 12, 1, 9)),
            PraiseEntry(content: "점검 12/16-a", createdAt: day(2026, 12, 16, 8)),
            PraiseEntry(content: "점검 12/16-b", createdAt: day(2026, 12, 16, 21)),
            PraiseEntry(content: "점검 11/30 (다른 달)", createdAt: day(2026, 11, 30, 23)),
            PraiseEntry(content: "점검 1/1 (다른 달)", createdAt: day(2027, 1, 1, 0)),
        ]
        let spots = PraiseGarden.spots(for: december, entries: entries, calendar: cal)
        let spotChecks: [(String, Bool)] = [
            ("count \(spots.count)", spots.count == 35),
            ("blanks", spots[0].isBlank && spots[1].isBlank && spots[0].day == nil),
            ("day1 \(spots[2].dayNumber)", spots[2].dayNumber == 1),
            ("day1 bud", spots[2].entryCount == 1 && spots[2].bloom == .bud),
            ("day16 \(spots[17].dayNumber)", spots[17].dayNumber == 16),
            ("day16 bloom", spots[17].entryCount == 2 && spots[17].bloom == .bloom),
            ("day2 none", spots[3].entryCount == 0 && spots[3].bloom == .none),
            ("last day", spots[32].dayNumber == 31 && spots[33].isBlank && spots[34].isBlank),
            ("total \(spots.reduce(0) { $0 + $1.entryCount })", spots.reduce(0) { $0 + $1.entryCount } == 3),
            ("indexes", spots.enumerated().allSatisfy { $0.offset == $0.element.index }),
            ("full", GardenBloom(count: 3) == .full && GardenBloom(count: 9) == .full && GardenBloom(count: 0) == .none),
        ]
        if let failed = spotChecks.first(where: { !$0.1 }) { return "garden spots: \(failed.0)" }

        // 5) 빈 달: 2026년 2월 (28일, 1일 일요일) → 28칸, 모두 0
        let february = PraiseGarden.spots(for: day(2026, 2, 10), entries: entries, calendar: cal)
        if february.count != 28 || february.first?.dayNumber != 1 || february.contains(where: { $0.entryCount > 0 }) {
            return "garden: february \(february.count) spots"
        }

        // 6) 제목
        let title = PraiseGarden.title(for: december, flower: .sunflower, calendar: cal)
        if title != "12월의 정원 · 해바라기" { return "garden title: \(title)" }

        // 7) 결산 기간 → 정원에 보여 줄 달
        let now = day(2026, 12, 16)
        guard let week = SummaryPeriod.week.interval(offset: 0, calendar: cal, now: day(2026, 12, 1)),
              let year2026 = SummaryPeriod.year.interval(offset: 0, calendar: cal, now: now),
              let year2025 = SummaryPeriod.year.interval(offset: -1, calendar: cal, now: now)
        else { return "garden: no intervals" }
        // 2026-11-29(일) ~ 12-05 주는 시작하는 달(11월)
        let weekMonth = PraiseGarden.month(for: .week, interval: week, busiestMonthStart: nil, calendar: cal, now: now)
        if cal.component(.month, from: weekMonth) != 11 { return "garden: week month \(weekMonth)" }
        let busiest = day(2026, 3, 1, 0)
        if PraiseGarden.month(for: .year, interval: year2026, busiestMonthStart: busiest, calendar: cal, now: now) != busiest {
            return "garden: year busiest month"
        }
        let thisMonth = PraiseGarden.month(for: .year, interval: year2026, busiestMonthStart: nil, calendar: cal, now: now)
        if cal.component(.month, from: thisMonth) != 12 { return "garden: empty this year should show this month" }
        let lastYear = PraiseGarden.month(for: .year, interval: year2025, busiestMonthStart: nil, calendar: cal, now: now)
        if cal.component(.month, from: lastYear) != 1 || cal.component(.year, from: lastYear) != 2025 {
            return "garden: empty past year should show January"
        }

        // 8) 칸 그림 단계: 0 흙 / 1 봉오리 / 2 조금 핀 꽃 / 3 활짝 + 반짝이 / 많을수록 크게·곁꽃
        let looks = [0, 1, 2, 3, 4, 6, 20].map { GardenPlantLook(count: $0) }
        let lookChecks: [(String, Bool)] = [
            ("0 none", looks[0].bloom == .none && looks[0].headRadius == 0),
            ("1 bud", looks[1].bloom == .bud && looks[1].openness == 0),
            ("2 partly open", looks[2].bloom == .bloom && looks[2].openness > 0 && looks[2].openness < 1),
            ("3 full sparkle", looks[3].bloom == .full && looks[3].openness == 1 && looks[3].sparkles >= 2 && looks[3].companions == 0),
            ("sizes grow", looks[1].headRadius < looks[2].headRadius && looks[2].headRadius < looks[3].headRadius
                && looks[3].headRadius < looks[4].headRadius && looks[4].headRadius <= looks[5].headRadius),
            ("companions", looks[4].companions == 1 && looks[5].companions == 2),
            ("max size", looks[6].headRadius <= 14 && looks[6].headRadius == looks[5].headRadius),
        ]
        if let failed = lookChecks.first(where: { !$0.1 }) { return "garden look: \(failed.0)" }

        // 9) 꽃 색: 처음 12종 꽃잎 색이 서로 다르고(24종 전체는 위에서 묶음으로 확인), 테마를 바꾸면 꽃잎·잎·흙 색이 바뀐다
        let lilacPetals = GardenFlower.classic.map { TCFlowerPalette.paint(for: $0, theme: .lilac).petal }
        if Set(lilacPetals.map { "\($0)" }).count != 12 { return "garden: classic flower colors repeat" }
        for flower in GardenFlower.allCases {
            if TCFlowerPalette.paint(for: flower, theme: .lilac).petal == TCFlowerPalette.paint(for: flower, theme: .mint).petal {
                return "garden: \(flower) petal ignores theme"
            }
        }
        if TCFlowerPalette.garden(theme: .lilac).leaf == TCFlowerPalette.garden(theme: .pink).leaf
            || TCFlowerPalette.garden(theme: .lilac).soil == TCFlowerPalette.garden(theme: .mint).soil {
            return "garden: leaf/soil ignore theme"
        }

        // 10) 굵은 선 카툰 스타일 (아이콘 V1): 모든 꽃·테마가 같은 먹갈색 외곽선, 24종 얼굴이 모두 다르고, 40pt 칸에서도 선이 굵다
        let outline = TCFlowerPalette.garden(theme: .lilac).outline
        for theme in AppTheme.allCases {
            if TCFlowerPalette.garden(theme: theme).outline != outline { return "garden: outline changes with theme \(theme)" }
            for flower in GardenFlower.allCases where TCFlowerPalette.paint(for: flower, theme: theme).line != outline {
                return "garden: \(flower) outline differs"
            }
        }
        let faces = Set(GardenFlower.allCases.map { TCFlowerPainter.face(for: $0) })
        if faces.count != GardenFlower.allCases.count { return "garden: faces repeat (\(faces.count))" }
        if Set(faces.map(\.eyes)).count < 5 || Set(faces.map(\.mouth)).count < 5 { return "garden: face variety" }
        let widths = [6.5, 10, 12.5, 14, 30, 50].map { TCFlowerPainter.lineWidth(radius: $0) }
        if widths[2] < 0.9 || zip(widths, widths.dropFirst()).contains(where: { $0 > $1 }) || widths[5] > 50 * 0.06 {
            return "garden: line widths \(widths)"
        }

        // 11) 꽃다발 포장지는 테마와 상관없이 크라프트지 색 고정, 리본만 테마 색 (라일락·연핑크·연두가 서로 다르다)
        let kraft = TCFlowerPalette.garden(theme: .lilac)
        for theme in AppTheme.allCases {
            let garden = TCFlowerPalette.garden(theme: theme)
            if garden.wrap != TCRGB(hex: TCFlowerPalette.kraftHex).color || garden.wrapShade != TCRGB(hex: TCFlowerPalette.kraftShadeHex).color
                || garden.wrap != kraft.wrap || garden.wrapShade != kraft.wrapShade {
                return "garden: bouquet wrap changes with theme \(theme)"
            }
        }
        let ribbons = [AppTheme.lilac, .pink, .mint].map { "\(TCFlowerPalette.garden(theme: $0).ribbon)" }
        if Set(ribbons).count != 3 { return "garden: ribbon ignores theme" }

        print("SELFTEST garden ok")
        return nil
    }

    /// 사용자 칩: 만들기(15자·중복 방지) → 누르면 빠른 기록 → 다시 열어도 유지 → 랭킹 → 숨기기·지우기(최소 1개) → 기본 칩 복원
    /// → 위젯 칩 고르기 · 위젯 우편함 (점검용 UserDefaults·임시 폴더, 실제 칩 목록은 건드리지 않음)
    private static func customChipChecks() -> String? {
        let suite = "ppudut.selftest.customChips"
        guard let defaults = UserDefaults(suiteName: suite) else { return "customChip: defaults" }
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        let chips = QuickChipStore(defaults: defaults)
        if chips.visibleChips.map(\.id) != QuickPraiseChip.builtIns.map(\.id) { return "customChip: starts with built-ins" }

        // 1) 문구 검사
        let problems: [(String, Bool)] = [
            ("empty", chips.problem(with: "   ") == .empty),
            ("15 ok", chips.problem(with: "가나다라마 바사아자 차카타파") == nil),          // 공백 포함 15자
            ("16 too long", chips.problem(with: "가나다라마 바사아자 차카타파하") == .tooLong),
            ("duplicate", chips.problem(with: " 물 한잔  마심 ") == .duplicate("물 한 잔 마심")),
            ("case", chips.problem(with: "Water") == nil),
            ("normalize", QuickChipStore.normalizedTitle("  책   10쪽 ") == "책 10쪽"),
        ]
        if let failed = problems.first(where: { !$0.1 }) { return "customChip: problem \(failed.0)" }

        // 2) 만들기
        guard case .success(let reading) = chips.add(title: " 책 10쪽 읽음 ", symbol: "book", tintRaw: "pink") else {
            return "customChip: add failed"
        }
        if case .success = chips.add(title: "책 10쪽읽음") { return "customChip: duplicate added" }
        if case .success = chips.add(title: String(repeating: "가", count: 16)) { return "customChip: long added" }
        guard case .success(let english) = chips.add(title: "Read 10p") else { return "customChip: english add" }
        if case .success = chips.add(title: "read 10P") { return "customChip: case duplicate added" }
        let basic: [(String, Bool)] = [
            ("title", reading.title == "책 10쪽 읽음"),
            ("id", reading.id.hasPrefix("custom-") && !reading.isBuiltIn),
            ("style", reading.systemImage == "book" && reading.tintTheme == .pink && reading.category == nil),
            ("order", chips.visibleChips.suffix(2).map(\.id) == [reading.id, english.id]),
            ("count", chips.chips.count == 10),
        ]
        if let failed = basic.first(where: { !$0.1 }) { return "customChip: \(failed.0)" }

        // 3) 다시 열어도 그대로 (같은 저장소를 새로 읽기)
        let reopened = QuickChipStore(defaults: defaults)
        if reopened.chips != chips.chips { return "customChip: reopen" }

        // 4) 누르면 빠른 기록 + 랭킹에 함께 집계
        let cal = Calendar.praise
        let store = PraiseStore(repository: InMemoryPraiseRepository(), calendar: cal)
        guard store.add(reading), store.add(reading), store.add(reading), store.add(QuickPraiseChip.builtIns[0]) else {
            return "customChip: tap failed"
        }
        let quick = store.todayEntries.filter { $0.content == "책 10쪽 읽음" }
        if quick.count != 3 || !quick.allSatisfy({ $0.source == .quick && $0.category == nil }) { return "customChip: entries" }
        let ranking = PraiseRanking.top(3, from: store.entries)
        if ranking.first?.title != "책 10쪽 읽음" || ranking.first?.count != 3 { return "customChip: ranking \(ranking.map(\.title))" }

        // 5) 고치기 (자기 문구 그대로는 중복 아님, 다른 칩 문구는 안 됨)
        if case .failure = chips.update(id: reading.id, title: "책 10쪽 읽음", symbol: "leaf", tintRaw: nil) { return "customChip: update same" }
        if case .success = chips.update(id: reading.id, title: "제때 쉼", symbol: nil, tintRaw: nil) { return "customChip: update duplicate" }
        if chips.chip(id: reading.id)?.systemImage != "leaf" || chips.chip(id: reading.id)?.tintRaw != nil { return "customChip: update style" }

        // 6) 숨기기·지우기: 기본 칩은 숨김, 내 칩은 삭제, 마지막 1개는 남김
        if !chips.delete(id: "water") || chips.chip(id: "water")?.isHidden != true { return "customChip: built-in delete hides" }
        if !chips.delete(id: english.id) || chips.chip(id: english.id) != nil { return "customChip: custom delete" }
        for chip in chips.visibleChips.dropFirst() { chips.setHidden(true, id: chip.id) }
        guard chips.visibleChips.count == 1, let last = chips.visibleChips.first else { return "customChip: hide many" }
        if chips.setHidden(true, id: last.id) || chips.delete(id: last.id) || chips.visibleChips.count != 1 {
            return "customChip: last chip removed"
        }

        // 7) 기본 칩 복원: 기본 8개를 처음 문구로 보이게, 내 칩은 남김
        _ = chips.update(id: "task", title: "할 일 끝", symbol: nil, tintRaw: nil)
        chips.restoreDefaults()
        let restored: [(String, Bool)] = [
            ("built-ins", Array(chips.chips.prefix(8)) == QuickPraiseChip.builtIns),
            ("custom kept", chips.chip(id: reading.id) != nil),
            ("task title", chips.chip(id: "task")?.title == "할 일 1개 끝냄"),
        ]
        if let failed = restored.first(where: { !$0.1 }) { return "customChip: restore \(failed.0)" }

        if chips.chip(id: reading.id)?.isHidden != true { return "customChip: hidden custom stays hidden" }
        chips.setHidden(false, id: reading.id)

        // 8) 위젯: 칩 고르기 목록과 지운 칩 대신 채우기, 우편함은 누른 순간 문구로 남는다
        let picked = WidgetChipDefaults.chips([reading.id, "없는칩", "kind"], available: chips.visibleChips).map(\.id)
        if picked != [reading.id, "water", "kind"] { return "customChip: widget pick \(picked)" }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("selftest-chips-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let inbox = folder.appendingPathComponent(WidgetQuickPraiseInbox.fileName)
        let snapshotFile = folder.appendingPathComponent(WidgetSnapshot.fileName)
        guard WidgetQuickPraiseInbox.record(chipID: reading.id, chips: chips, inboxURL: inbox, snapshotURL: snapshotFile) else {
            return "customChip: widget record"
        }
        chips.delete(id: reading.id)   // 앱이 옮기기 전에 칩을 지워도
        let importStore = PraiseStore(repository: InMemoryPraiseRepository(), calendar: cal)
        if importStore.importWidgetQuickPraises(from: inbox) != 1 || importStore.entries.first?.content != "책 10쪽 읽음" {
            return "customChip: widget import"
        }
        if WidgetQuickPraiseInbox.record(chipID: reading.id, chips: chips, inboxURL: inbox, snapshotURL: snapshotFile) {
            return "customChip: deleted chip recorded"
        }

        print("SELFTEST customChip ok")
        return nil
    }

    // MARK: - 홈 화면 위젯

    private static func widgetChecks() -> String? {
        let cal = Calendar.praise
        func day(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
            cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }
        let now = day(2026, 12, 16, 15)
        let entries = [
            PraiseEntry(content: "점검 오늘 a", createdAt: day(2026, 12, 16, 8)),
            PraiseEntry(content: "점검 오늘 b", createdAt: day(2026, 12, 16, 21)),
            PraiseEntry(content: "점검 12/1", createdAt: day(2026, 12, 1, 9)),
            PraiseEntry(content: "점검 11/30 (다른 달)", createdAt: day(2026, 11, 30, 23)),
        ]
        let snapshot = WidgetSnapshot.make(entries: entries, themeRaw: "mint", now: now, calendar: cal)
        let nextDay = snapshot.adjusted(to: day(2026, 12, 17, 0), calendar: cal)
        let nextMonth = snapshot.adjusted(to: day(2027, 1, 1, 0), calendar: cal)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let roundTrip = (try? encoder.encode(snapshot)).flatMap { try? decoder.decode(WidgetSnapshot.self, from: $0) }
        let checks: [(String, Bool)] = [
            ("today \(snapshot.todayCount)", snapshot.todayCount == 2),
            ("days \(snapshot.monthDayCounts.count)", snapshot.monthDayCounts.count == 31),
            ("day1", snapshot.monthDayCounts[0] == 1 && snapshot.monthDayCounts[15] == 2),
            ("total", snapshot.monthTotal == 3 && snapshot.recordedDays == 2),
            ("blanks \(snapshot.leadingBlanks)", snapshot.leadingBlanks == 2),
            ("flower", snapshot.flower(calendar: cal) == GardenFlower.of(year: 2026, month: 12) && snapshot.month(calendar: cal) == 12),
            ("theme", snapshot.themeRaw == "mint"),
            ("next day resets today", nextDay.todayCount == 0 && nextDay.monthTotal == 3),
            ("next month empty", nextMonth.monthTotal == 0 && nextMonth.month(calendar: cal) == 1 && nextMonth.themeRaw == "mint"
                && nextMonth.leadingBlanks == 5),
            ("codable", roundTrip == snapshot),
            ("cheer", WidgetSnapshot.cheer(todayCount: 0) != WidgetSnapshot.cheer(todayCount: 3)),
            ("deep link home", AppTab(deepLink: URL(string: "ppudut://home")!) == .home),
            ("deep link summary", AppTab(deepLink: URL(string: "ppudut://summary")!) == .summary),
            ("deep link other", AppTab(deepLink: URL(string: "https://summary")!) == nil),
            ("deep link write", AppTab(deepLink: URL(string: "ppudut://write")!) == .home
                && AppTab.opensComposer(URL(string: "ppudut://write")!) && !AppTab.opensComposer(URL(string: "ppudut://home")!)),
            ("four tabs", AppTab.allCases == [.home, .calendar, .summary, .settings]),
            ("deep link garden", AppTab(deepLink: URL(string: "ppudut://garden")!) == .summary
                && AppTab.opensGarden(URL(string: "ppudut://garden")!) && !AppTab.opensGarden(URL(string: "ppudut://summary")!)),
            ("today texts \(snapshot.todayTexts)", snapshot.todayTexts == ["점검 오늘 b", "점검 오늘 a"]),
            ("next day clears texts", nextDay.todayTexts.isEmpty),
            ("flag", FeatureFlags.widgets),
        ]
        if let failed = checks.first(where: { !$0.1 }) { return "widget: \(failed.0)" }
        print("SELFTEST widget ok")
        return nil
    }

    /// 달마다 꽃씨: 한 번 정하면 그대로 · 최근 12개월 꽃 빼기 · 24종 한 바퀴 · 지난달은 예전 공식 · 꽃씨 도착 안내
    private static func flowerSeedChecks() -> String? {
        let cal = Calendar.praise
        func month(_ year: Int, _ month: Int) -> Date { cal.date(from: DateComponents(year: year, month: month, day: 10, hour: 12))! }
        let suite = "selftest.seeds.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { return "seeds: defaults" }
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = MonthFlowerSeedStore(defaults: defaults, calendar: cal)
        var generator = SeededGenerator(seed: 2026)

        // 1) 2026-12 첫 진입: 지난달(11월)은 예전 공식(장미)으로 굳고, 12월은 무작위 · 최근 12개월 꽃 제외
        let now = month(2026, 12)
        let december = store.drawSeed(for: now, using: &generator)
        let recent = store.recentFlowers(before: now, months: 12)
        let november = store.storedFlower(for: month(2026, 11))
        // 2) 다시 뽑아도 · 새 저장소로 다시 켜도 그대로
        let again = store.drawSeed(for: now, using: &generator)
        let reopened = MonthFlowerSeedStore(defaults: defaults, calendar: cal)
        let reopenedFlower = reopened.flower(for: now, now: now)
        // 3) 꽃씨 도착: 한 번 보여 주고 확인하면 닫힌다
        let arrival = reopened.arrival(now: now)
        reopened.dismissArrival()
        let afterDismiss = MonthFlowerSeedStore(defaults: defaults, calendar: cal).arrival(now: now)
        // 4) 아직 오지 않은 달은 저장하지 않는다
        _ = reopened.flower(for: month(2027, 3), now: now)
        let futureStored = reopened.storedFlower(for: month(2027, 3))

        let basics: [(String, Bool)] = [
            ("november legacy", november == GardenFlower.legacy(year: 2026, month: 11) && november == .rose),
            // 2025-12 ~ 2026-11 예전 공식 꽃 (2025-12 와 2026-05 가 같은 해바라기라 11종)
            ("recent \(recent.count)", recent.count == 11 && !recent.contains(december)),
            ("same again", again == december && reopenedFlower == december),
            ("arrival", arrival?.flower == december && arrival?.month == 12 && afterDismiss == nil),
            ("future not stored", futureStored == nil),
            ("message", MonthFlowerSeedStore.arrivalMessage(month: 12, flower: .forgetMeNot)
                == "12월의 꽃씨 '물망초'를 받았어요! 오늘부터 하나씩 틔워 볼까요?"
                && MonthFlowerSeedStore.arrivalMessage(month: 5, flower: .lotus).contains("'연꽃'을 받았어요")),
        ]
        if let failed = basics.first(where: { !$0.1 }) { return "seeds: \(failed.0)" }

        // 5) 4년(48달) 동안 달마다 뽑기: 최근 12개월과 겹치지 않고, 한 바퀴(24종)를 다 돈 뒤에야 같은 꽃이 다시 나온다
        let longSuite = "selftest.seeds.long.\(UUID().uuidString)"
        guard let longDefaults = UserDefaults(suiteName: longSuite) else { return "seeds: long defaults" }
        defer { longDefaults.removePersistentDomain(forName: longSuite) }
        let long = MonthFlowerSeedStore(defaults: longDefaults, calendar: cal)
        var drawn: [GardenFlower] = []
        for index in 0..<48 {
            let date = cal.date(byAdding: .month, value: index, to: month(2027, 1))!
            let recentBefore = long.recentFlowers(before: date, months: 12)
            let flower = long.drawSeed(for: date, using: &generator)
            if recentBefore.contains(flower) { return "seeds: month \(index) repeats a recent flower \(flower.label)" }
            drawn.append(flower)
        }
        // 2027-01 직전 12개월(2026년)은 예전 공식 꽃 12종이라 첫 꽃씨는 새 12종 중 하나
        if GardenFlower.classic.contains(drawn[0]) { return "seeds: first draw \(drawn[0].label)" }
        // 처음 24달 안에서는 같은 꽃이 두 번 나오지 않는다 (한 바퀴)
        if Set(drawn.prefix(24)).count != 24 { return "seeds: first cycle \(Set(drawn.prefix(24)).count)" }
        if Set(drawn).count != 24 { return "seeds: all flowers \(Set(drawn).count)" }

        print("SELFTEST flowerSeed ok")
        return nil
    }

    /// 테스트용 고정 난수 (같은 seed 면 늘 같은 순서)
    private struct SeededGenerator: RandomNumberGenerator {
        var state: UInt64
        init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 | 1 }
        mutating func next() -> UInt64 {
            state ^= state << 13
            state ^= state >> 7
            state ^= state << 17
            return state
        }
    }

    /// 위젯 종류 · 위젯 편집 · 빠른 뿌듯 우편함 (임시 폴더에서 App Group 대신 확인)
    private static func widgetOptionChecks() -> String? {
        let cal = Calendar.praise
        func day(_ d: Int, _ hour: Int) -> Date { cal.date(from: DateComponents(year: 2026, month: 12, day: d, hour: hour))! }
        let now = day(16, 15)

        // 1) 위젯 편집 선택지
        let builtIns = QuickPraiseChip.builtIns
        let defaults = WidgetChipDefaults.chips(WidgetChipDefaults.ids, available: builtIns).map(\.id)
        let fallback = WidgetChipDefaults.chips(["learn", "없는칩", "kind"], available: builtIns).map(\.id)
        let optionChecks: [(String, Bool)] = [
            ("theme app", WidgetThemeChoice.app.resolved(appThemeRaw: "mint") == .mint),
            ("theme fixed", WidgetThemeChoice.pink.resolved(appThemeRaw: "mint") == .pink),
            ("theme unknown", WidgetThemeChoice.app.resolved(appThemeRaw: "?") == .lilac),
            ("theme count", WidgetThemeChoice.allCases.count == AppTheme.allCases.count + 1
                && AppTheme.allCases.allSatisfy { WidgetThemeChoice(rawValue: $0.rawValue) != nil }),
            ("tap urls", WidgetTapTarget.allCases.map(\.url.absoluteString) == ["ppudut://write", "ppudut://home", "ppudut://garden"]),
            ("tap tabs", WidgetTapTarget.allCases.compactMap { AppTab(deepLink: $0.url) } == [.home, .home, .summary]),
            ("chip defaults \(defaults)", defaults == ["water", "task", "walk"]),
            ("chip fallback \(fallback)", fallback == ["learn", "water", "kind"]),
            ("eight chips", QuickPraiseChip.builtIns.count == 8),
            ("lock goal", PpudutLockRectangularView.shortCheer(todayCount: 3) != PpudutLockRectangularView.shortCheer(todayCount: 0)),
        ]
        if let failed = optionChecks.first(where: { !$0.1 }) { return "widgetOptions: \(failed.0)" }

        // 2) 빠른 칩: 위젯 쪽 기록 → 요약 숫자 바로 증가 → 앱이 우편함을 실제 기록으로 옮김
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("selftest-widget-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let inbox = folder.appendingPathComponent(WidgetQuickPraiseInbox.fileName)
        let snapshotFile = folder.appendingPathComponent(WidgetSnapshot.fileName)
        let repository = InMemoryPraiseRepository()
        try? repository.insert(PraiseEntry(content: "점검 위젯 앱 기록", createdAt: day(16, 9)))
        let store = PraiseStore(repository: repository, calendar: cal)
        store.reload()
        let base = WidgetSnapshot.make(entries: store.entries, themeRaw: "lilac", now: now, calendar: cal)
        if (try? base.save(to: snapshotFile)) != true { return "widgetOptions: snapshot file" }
        if base.todayCount != 1 { return "widgetOptions: base \(base.todayCount)" }
        let chipSuite = "ppudut.selftest.widgetChips"
        guard let chipDefaults = UserDefaults(suiteName: chipSuite) else { return "widgetOptions: chip defaults" }
        chipDefaults.removePersistentDomain(forName: chipSuite)
        defer { chipDefaults.removePersistentDomain(forName: chipSuite) }
        let chipList = QuickChipStore(defaults: chipDefaults)
        let recorded1 = WidgetQuickPraiseInbox.record(chipID: "water", now: day(16, 16), calendar: cal, chips: chipList,
                                                      inboxURL: inbox, snapshotURL: snapshotFile)
        let recorded2 = WidgetQuickPraiseInbox.record(chipID: "kind", now: day(16, 17), calendar: cal, chips: chipList,
                                                      inboxURL: inbox, snapshotURL: snapshotFile)
        let unknown = WidgetQuickPraiseInbox.record(chipID: "없는칩", now: day(16, 17), calendar: cal, chips: chipList,
                                                    inboxURL: inbox, snapshotURL: snapshotFile)
        let widgetView = WidgetSnapshot.load(from: snapshotFile)
        let pending = WidgetQuickPraiseInbox.peek(fileURL: inbox)
        let before = store.entries.count
        let imported = store.importWidgetQuickPraises(from: inbox)
        let importedEntries = store.entries.filter { $0.source == .quick }
        let again = store.importWidgetQuickPraises(from: inbox)
        let republished = WidgetSnapshot.make(entries: store.entries, themeRaw: "lilac", now: day(16, 18), calendar: cal)
        let noGroup = WidgetQuickPraiseInbox.record(chipID: "water", chips: chipList, inboxURL: nil, snapshotURL: nil)
        let quickChecks: [(String, Bool)] = [
            ("recorded", recorded1 && recorded2 && !unknown && !noGroup),
            ("pending \(pending.count)", pending.map(\.chipID) == ["water", "kind"]),
            ("widget count \(widgetView?.todayCount ?? -1)", widgetView?.todayCount == base.todayCount + 2),
            ("widget day", widgetView?.monthDayCounts[15] == base.monthDayCounts[15] + 2),
            ("widget texts \(widgetView?.todayTexts ?? [])", widgetView?.todayTexts.prefix(2) == ["친절했음", "물 한 잔 마심"]),
            ("imported \(imported)", imported == 2 && store.entries.count == before + 2),
            ("imported time", importedEntries.map(\.createdAt).sorted() == [day(16, 16), day(16, 17)]),
            ("imported content", Set(importedEntries.map(\.content)) == ["물 한 잔 마심", "친절했음"]
                && importedEntries.allSatisfy { $0.category != nil }),
            ("inbox emptied", again == 0 && WidgetQuickPraiseInbox.peek(fileURL: inbox).isEmpty),
            ("republished \(republished.todayCount)", republished.todayCount == widgetView?.todayCount
                && republished.todayTexts == widgetView?.todayTexts),
        ]
        if let failed = quickChecks.first(where: { !$0.1 }) { return "widgetOptions: \(failed.0)" }

        // 3) 예전 요약 파일(todayTexts 없음)도 읽힌다
        let legacy = #"{"generatedAt":1,"dayStart":1,"todayCount":1,"monthStart":1,"monthDayCounts":[1],"leadingBlanks":0,"themeRaw":"pink"}"#
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let old = try? decoder.decode(WidgetSnapshot.self, from: Data(legacy.utf8))
        if old?.themeRaw != "pink" || old?.todayTexts != [] { return "widgetOptions: legacy snapshot" }

        print("SELFTEST widgetOptions ok")
        return nil
    }

    // MARK: - 음성 기록

    private static func voiceChecks() -> String? {
        var draft = VoiceDraft()
        draft.receive("  오늘 계단으로 출근했어요  ")
        let first = draft.trimmed
        draft.text = "오늘 계단으로 출근했어요!"
        let checks: [(String, Bool)] = [
            ("elapsed 7", VoiceDraft.elapsedText(7) == "0:07"),
            ("elapsed 65", VoiceDraft.elapsedText(65) == "1:05"),
            ("spoken", VoiceDraft.spokenElapsed(65) == "1분 5초" && VoiceDraft.spokenElapsed(60) == "1분"
                && VoiceDraft.spokenElapsed(7) == "7초"),
            ("trimmed \(first)", first == "오늘 계단으로 출근했어요"),
            ("edited keeps recognized", draft.trimmed == "오늘 계단으로 출근했어요!"
                && draft.transcriptForSaving == "오늘 계단으로 출근했어요"),
            ("empty", !VoiceDraft().canSave && VoiceDraft().transcriptForSaving == nil),
            ("max length", { () -> Bool in var long = VoiceDraft(); long.receive(String(repeating: "가", count: 600))
                return long.trimmed.count == PraiseEntry.maxContentLength }()),
        ]
        if let failed = checks.first(where: { !$0.1 }) { return "voice: \(failed.0)" }

        // 저장: 음성 기록(source .voice)과 원문이 함께 남는다
        let store = PraiseStore(repository: InMemoryPraiseRepository())
        guard store.add(content: draft.trimmed, category: .growth, source: .voice, transcript: draft.transcriptForSaving),
              let saved = store.entries.first
        else { return "voice: save failed" }
        if saved.source != .voice || saved.transcript != "오늘 계단으로 출근했어요" || saved.content != "오늘 계단으로 출근했어요!" {
            return "voice: saved \(saved.source) \(String(describing: saved.transcript))"
        }
        if !FeatureFlags.voiceRecording || !FeatureFlags.speechRecognition { return "voice: feature flags off" }

        print("SELFTEST voice ok")
        return nil
    }

    // MARK: - 분기 · 나에게 주는 꽃다발

    private static func bouquetChecks() -> String? {
        let cal = Calendar.praise
        func day(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
            cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
        }
        let now = day(2026, 12, 16)

        // 1) 분기 구간: 10~12월, 지난 분기 7~9월, 2월이면 1~3월
        guard let q4 = SummaryPeriod.quarter.interval(offset: 0, calendar: cal, now: now),
              let q3 = SummaryPeriod.quarter.interval(offset: -1, calendar: cal, now: now),
              let q1 = SummaryPeriod.quarter.interval(offset: 0, calendar: cal, now: day(2026, 2, 28)),
              let lastQ4 = SummaryPeriod.quarter.interval(offset: -4, calendar: cal, now: now),
              let year = SummaryPeriod.year.interval(offset: 0, calendar: cal, now: now)
        else { return "bouquet: no intervals" }
        let quarterChecks: [(String, Bool)] = [
            ("q4 start", q4.start == day(2026, 10, 1, 0)),
            ("q4 end", q4.end == day(2027, 1, 1, 0)),
            ("q3", q3.start == day(2026, 7, 1, 0) && q3.end == day(2026, 10, 1, 0)),
            ("q1", q1.start == day(2026, 1, 1, 0) && q1.end == day(2026, 4, 1, 0)),
            ("last year q4", lastQ4.start == day(2025, 10, 1, 0)),
            ("label \(SummaryPeriod.quarter.label(for: q4, calendar: cal))",
             SummaryPeriod.quarter.label(for: q4, calendar: cal) == "2026년 4분기"),
        ]
        if let failed = quarterChecks.first(where: { !$0.1 }) { return "bouquet quarter: \(failed.0)" }

        // 2) 4분기 꽃다발: 10월 많이(9) · 11월 조금(2) · 12월 0개 (+ 구간 밖 기록은 빠진다)
        var entries: [PraiseEntry] = []
        for index in 0..<9 { entries.append(PraiseEntry(content: "점검 10월 \(index)", createdAt: day(2026, 10, 1 + index))) }
        entries.append(PraiseEntry(content: "점검 11월 a", createdAt: day(2026, 11, 3)))
        entries.append(PraiseEntry(content: "점검 11월 b", createdAt: day(2026, 11, 30, 23)))
        entries.append(PraiseEntry(content: "점검 9월 (밖)", createdAt: day(2026, 9, 30, 23)))
        entries.append(PraiseEntry(content: "점검 1월 (밖)", createdAt: day(2027, 1, 1, 0)))
        let bouquet = PraiseBouquet(interval: q4, entries: entries, calendar: cal, now: now, flowerFor: PraiseBouquet.legacyFlowers(cal))
        let layout = bouquet.layout()
        let flowerPlacements = layout.filter(\.isFlower)
        let bunchChecks: [(String, Bool)] = [
            ("months \(bouquet.bunches.map(\.month))", bouquet.bunches.map(\.month) == [10, 11, 12]),
            ("flowers", bouquet.bunches.map(\.flower) == [GardenFlower.of(year: 2026, month: 10),
                                                         GardenFlower.of(year: 2026, month: 11),
                                                         GardenFlower.of(year: 2026, month: 12)]),
            ("counts \(bouquet.bunches.map(\.count))", bouquet.bunches.map(\.count) == [9, 2, 0]),
            // 11개 → 분기 8송이, 기록 비율대로 [6, 2, 0]. 모두 하루 1개라 전부 봉오리
            ("blooms \(bouquet.bunches.map(\.blooms))", bouquet.bunches.map(\.blooms) == [6, 2, 0]),
            ("all buds", bouquet.budCount == 8 && bouquet.halfCount == 0 && bouquet.fullCount == 0),
            ("total", bouquet.total == 11 && !bouquet.isEmpty && bouquet.bloomCount == 8 && !bouquet.isYear),
            ("flower placements \(flowerPlacements.count)", flowerPlacements.count == 8),
            ("buds in front", flowerPlacements.allSatisfy { $0.layer == 2 }),
            ("sprout", layout.filter { $0.kind == .sprout }.count == 1),
            ("greens", layout.filter { if case .green = $0.kind { return true } else { return false } }.count >= 12),
            ("inside", layout.allSatisfy { (0...1).contains($0.point.x) && (0...1).contains($0.point.y) }),
            ("same every time", bouquet.layout() == layout),
            ("title", PraiseBouquet.title(isYear: false, start: q4.start, calendar: cal) == "4분기의 뿌듯 꽃다발"),
            ("year title", PraiseBouquet.title(isYear: true, start: year.start, calendar: cal) == "2026년의 나에게 주는 꽃다발"),
        ]
        if let failed = bunchChecks.first(where: { !$0.1 }) { return "bouquet: \(failed.0)" }

        // 2-1) 꽃 크기 단계: 4월에 하루 3·3·4·5개(큰 꽃) · 2·2개(중간) · 1·1·1개(봉오리) = 22개
        var staged: [PraiseEntry] = []
        for (dayIndex, perDay) in [3, 3, 4, 5, 2, 2, 1, 1, 1].enumerated() {
            for index in 0..<perDay {
                staged.append(PraiseEntry(content: "점검 단계 \(dayIndex)-\(index)", createdAt: day(2026, 4, 1 + dayIndex, 9 + index)))
            }
        }
        guard let q2Staged = SummaryPeriod.quarter.interval(offset: -2, calendar: cal, now: now) else { return "bouquet: no q2" }
        let stagedBouquet = PraiseBouquet(interval: q2Staged, entries: staged, calendar: cal, now: now, flowerFor: PraiseBouquet.legacyFlowers(cal))
        let april = stagedBouquet.bunches[0]
        let stagedLayout = stagedBouquet.layout()
        func sizes(_ stage: PraiseBouquet.Stage) -> [CGFloat] {
            stagedLayout.compactMap { item in
                if case let .flower(_, s) = item.kind, s == stage { return item.size } else { return nil }
            }
        }
        let fullSizes = sizes(.full)
        let halfSizes = sizes(.half)
        let budSizes = sizes(.bud)
        let stageChecks: [(String, Bool)] = [
            ("april days \(april.budDays)/\(april.halfDays)/\(april.fullDays)",
             april.budDays == 3 && april.halfDays == 2 && april.fullDays == 4 && april.recordedDays == 9),
            ("stems \(stagedBouquet.bloomCount)", stagedBouquet.total == 22 && stagedBouquet.bloomCount == 12),
            ("split \(april.buds)/\(april.halves)/\(april.fulls)", april.buds == 4 && april.halves == 3 && april.fulls == 5),
            ("full scale", april.fullScale > 1 && april.fullScale <= 1.15),
            ("size order", (fullSizes.min() ?? 0) > (halfSizes.max() ?? 1) && (halfSizes.min() ?? 0) > (budSizes.max() ?? 1)),
            ("stage scale", abs((halfSizes.first ?? 0) / (fullSizes.last ?? 1) - 0.8 / april.fullScale) < 0.08),
            ("layers", stagedLayout.contains { $0.isFlower && $0.layer == 0 } && stagedLayout.contains { $0.isFlower && $0.layer == 1 }
                && budSizes.count == 4 && stagedLayout.filter { $0.isFlower && $0.layer == 2 }.count == 4),
            ("empty months sprouts", stagedLayout.filter { $0.kind == .sprout }.count == 2),
            ("stage text", PraiseBouquetText.stages(stagedBouquet) == "큰 꽃 5 · 중간 꽃 3 · 봉오리 4"),
        ]
        if let failed = stageChecks.first(where: { !$0.1 }) { return "bouquet stage: \(failed.0)" }

        // 2-2) 송이 수 규칙: 많이 남길수록 뚜렷하게 늘어난다
        let quarterStems = [4, 17, 50, 100].map { PraiseBouquet.stemCount(total: $0, isYear: false) }
        let yearStems = [4, 17, 50, 100, 365].map { PraiseBouquet.stemCount(total: $0, isYear: true) }
        let monotonic = (1...400).allSatisfy { PraiseBouquet.stemCount(total: $0, isYear: false) >= PraiseBouquet.stemCount(total: $0 - 1, isYear: false)
            && PraiseBouquet.stemCount(total: $0, isYear: true) >= PraiseBouquet.stemCount(total: $0 - 1, isYear: true) }
        let stemChecks: [(String, Bool)] = [
            ("quarter \(quarterStems)", quarterStems == [5, 11, 20, 28]),
            ("quarter ends", PraiseBouquet.stemCount(total: 1, isYear: false) == 3 && PraiseBouquet.stemCount(total: 0, isYear: false) == 0
                && PraiseBouquet.stemCount(total: 60, isYear: false) == 22 && PraiseBouquet.stemCount(total: 500, isYear: false) == 28),
            ("year \(yearStems)", yearStems == [6, 11, 20, 28, 42] && PraiseBouquet.stemCount(total: 1, isYear: true) == 5
                && PraiseBouquet.stemCount(total: 2000, isYear: true) == 42),
            ("monotonic", monotonic),
            ("distribute", PraiseBouquet.distribute(8, weights: [9, 2, 0]) == [6, 2, 0]
                && PraiseBouquet.distribute(2, weights: [3, 2, 4], preferLast: true) == [0, 1, 1]
                && PraiseBouquet.distribute(10, weights: [1, 1, 1], preferLast: true).reduce(0, +) == 10
                && PraiseBouquet.distribute(0, weights: [1, 2]) == [0, 0]),
        ]
        if let failed = stemChecks.first(where: { !$0.1 }) { return "bouquet stems: \(failed.0)" }

        // 3) 연간 꽃다발: 12달, 빈 기간은 빈 상태
        let yearly = PraiseBouquet(interval: year, entries: entries, calendar: cal, now: now, flowerFor: PraiseBouquet.legacyFlowers(cal))
        if yearly.bunches.count != 12 || Set(yearly.bunches.map(\.flower)).count != 12 { return "bouquet: year months" }
        // 연간에는 9월 30일 기록도 들어간다 (1월 1일은 다음 해)
        if yearly.total != 12 { return "bouquet: year total \(yearly.total)" }
        // 2분기(4~6월)에는 점검 기록이 없다 (3분기에는 9월 30일 기록이 있다)
        guard let q2 = SummaryPeriod.quarter.interval(offset: -2, calendar: cal, now: now) else { return "bouquet: no q2" }
        let empty = PraiseBouquet(interval: q2, entries: entries, calendar: cal, now: now, flowerFor: PraiseBouquet.legacyFlowers(cal))
        if !empty.isEmpty || empty.bloomCount != 0 || empty.bunches.count != 3 { return "bouquet: empty quarter" }
        // 기록이 없어도 초록 풀 바탕은 깔린다
        if empty.layout().contains(where: \.isFlower) || empty.layout().filter({ $0.kind == .sprout }).count != 3 {
            return "bouquet: empty greens"
        }

        // 4) 꽃다발 카드 그림 크기: 1080 × 1350
        let size: CGSize? = MainActor.assumeIsolated {
            let renderer = ImageRenderer(content: BouquetShareCard(bouquet: bouquet, title: "점검"))
            renderer.scale = 3
            guard let image = renderer.uiImage else { return nil }
            return CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        }
        if size != CGSize(width: 1080, height: 1350) { return "bouquet card size \(String(describing: size))" }

        // 5) 올해의 뿌듯 카드: 실제 기록에서 센 값 + 1080 × 1920
        let yearStats = PraiseStatistics(entries: entries, interval: year, granularity: .month, calendar: cal, now: now)
        let yearCard = YearPraiseCard(statistics: yearStats)
        let yearCardChecks: [(String, Bool)] = [
            ("year", yearCard.year == 2026),
            ("total \(yearCard.total)", yearCard.total == 12),
            ("days \(yearCard.recordedDays)", yearCard.recordedDays == 12),
            ("streak \(yearCard.longestStreak)", yearCard.longestStreak == 10),
            ("top \(yearCard.top.count)", yearCard.top.count == 3),
            ("cheer", yearCard.cheer == YearPraiseCard.cheer(total: 12) && !yearCard.cheer.isEmpty),
            ("spoken", yearCard.spokenSummary.contains("뿌듯 12개")),
            ("empty", YearPraiseCard(statistics: PraiseStatistics(entries: [], interval: year, granularity: .month,
                                                                 calendar: cal, now: now)).isEmpty),
        ]
        if let failed = yearCardChecks.first(where: { !$0.1 }) { return "year card: \(failed.0)" }
        let yearSize: CGSize? = MainActor.assumeIsolated {
            let renderer = ImageRenderer(content: YearPraiseCardView(card: yearCard, bouquet: yearly))
            renderer.scale = 3
            guard let image = renderer.uiImage else { return nil }
            return CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
        }
        if yearSize != CGSize(width: 1080, height: 1920) { return "year card size \(String(describing: yearSize))" }

        print("SELFTEST bouquet ok")
        return nil
    }
    // MARK: - 1.2 나만의 카테고리

    /// 나만의 카테고리: 검사(빈 이름·8자·중복·최대 12개·아이콘·색) → 만들기 → 다시 열기 →
    /// 기록 저장(SwiftData 파일을 닫고 다시 열기) → 결산 CategoryCount → 숨겨도 예전 기록은 그대로
    private static func customCategoryChecks() -> String? {
        let suite = "ppudut.selftest.customCategories"
        guard let defaults = UserDefaults(suiteName: suite) else { return "customCategory: defaults" }
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        let categories = CustomCategoryStore(defaults: defaults)
        if !categories.categories.isEmpty { return "customCategory: starts empty" }

        // 1) 검사
        let rest = PraiseCategory.rest.label
        let problems: [(String, Bool)] = [
            ("empty", categories.problem(with: "   ") == .empty),
            ("8 ok", categories.problem(with: "가나다라 마바사") == nil),            // 공백 포함 8자
            ("9 too long", categories.problem(with: "가나다라 마바사아") == .tooLong),
            ("built-in duplicate", categories.problem(with: " \(rest) ") == .duplicate(rest)),
            ("symbol", categories.problem(title: "운동", symbol: "trash", tint: 0) == .invalidSymbol),
            ("tint", categories.problem(title: "운동", symbol: "dumbbell", tint: 8) == .invalidTint),
            ("normalize", CustomCategoryStore.normalizedTitle("  아침   운동 ") == "아침 운동"),
        ]
        if let failed = problems.first(where: { !$0.1 }) { return "customCategory: problem \(failed.0)" }

        // 2) 만들기
        guard case .success(let workout) = categories.add(title: " 운동 ", symbol: "dumbbell", tint: 6) else {
            return "customCategory: add failed"
        }
        if case .failure(.duplicate("운동")) = categories.add(title: "운 동", symbol: "star", tint: 0) {} else {
            return "customCategory: duplicate added"
        }
        if case .success = categories.add(title: String(repeating: "가", count: 9), symbol: "star", tint: 0) {
            return "customCategory: long added"
        }
        let basic: [(String, Bool)] = [
            ("title", workout.title == "운동"),
            ("id", workout.id.hasPrefix(CustomCategory.idPrefix) && workout.id.count == 10),
            ("style", workout.symbol == "dumbbell" && workout.tintIndex == 6 && !workout.isHidden),
            ("count", categories.visibleCategories.map(\.id) == [workout.id]),
        ]
        if let failed = basic.first(where: { !$0.1 }) { return "customCategory: \(failed.0)" }

        // 3) 최대 12개 (보이는 것 기준)
        for index in 1...11 {
            guard case .success = categories.add(title: "분류\(index)", symbol: "star", tint: index % 8) else {
                return "customCategory: add #\(index)"
            }
        }
        if case .failure(.tooMany) = categories.add(title: "분류12", symbol: "star", tint: 0) {} else {
            return "customCategory: 13th not rejected"
        }

        // 4) 다시 열어도 그대로
        let reopened = CustomCategoryStore(defaults: defaults)
        if reopened.categories != categories.categories { return "customCategory: reopen" }

        // 5) 기록 저장 → SwiftData 파일을 다시 열어 읽기 (옵셔널 새 속성 customCategoryRawValue)
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("selftest-custom-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let cal = Calendar.praise
        var loaded: [PraiseEntry] = []
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let storeURL = folder.appendingPathComponent("SelfTestCustom.store")
            do {
                let store = PraiseStore(repository: try SwiftDataPraiseRepository(storeURL: storeURL), calendar: cal)
                guard store.add(content: "30분 걷기", category: nil, customCategoryID: workout.id),
                      store.add(content: "푹 쉼", category: .rest),
                      store.add(content: "둘 다 줌", category: .growth, customCategoryID: workout.id),
                      store.add(content: "없는 카테고리", category: nil, customCategoryID: "c-missing0")
                else { return "customCategory: save failed" }
            }
            loaded = try SwiftDataPraiseRepository(storeURL: storeURL).fetchAll()
        } catch {
            return "customCategory: swiftdata \(error)"
        }
        guard let walk = loaded.first(where: { $0.content == "30분 걷기" }),
              let both = loaded.first(where: { $0.content == "둘 다 줌" }),
              let missing = loaded.first(where: { $0.content == "없는 카테고리" }),
              let restEntry = loaded.first(where: { $0.content == "푹 쉼" })
        else { return "customCategory: reload count \(loaded.count)" }
        let stored: [(String, Bool)] = [
            ("custom kept", walk.customCategoryID == workout.id && walk.category == nil),
            ("one of two", both.category == .growth && both.customCategoryID == nil),
            ("built-in untouched", restEntry.category == .rest && restEntry.customCategoryID == nil),
            ("selection", walk.categorySelectionID == workout.id && restEntry.categorySelectionID == "rest"),
            ("split custom", PraiseCategoryItem.split(selectionID: workout.id).category == nil
                && PraiseCategoryItem.split(selectionID: workout.id).customCategoryID == workout.id),
            ("split built-in", PraiseCategoryItem.split(selectionID: "rest").category == .rest
                && PraiseCategoryItem.split(selectionID: "rest").customCategoryID == nil),
            ("item", PraiseCategoryItem.resolve(category: walk.category, customCategoryID: walk.customCategoryID, store: reopened)?.title == "운동"),
            ("missing → uncategorized", PraiseCategoryItem.resolve(category: nil, customCategoryID: missing.customCategoryID, store: reopened)?.kind == .uncategorized),
            ("none → nil", PraiseCategoryItem.resolve(category: nil, customCategoryID: nil, store: reopened) == nil),
        ]
        if let failed = stored.first(where: { !$0.1 }) { return "customCategory: \(failed.0)" }

        // 6) 결산: 기본 → 나만의 → 미분류(찾지 못한 id 포함), 0건은 없음
        guard let today = cal.dateInterval(of: .day, for: .now) else { return "customCategory: interval" }
        func statistics() -> PraiseStatistics {
            PraiseStatistics(entries: loaded, interval: today, granularity: .day, calendar: cal,
                             customCategories: reopened.categories)
        }
        let stats = statistics()
        let rows = stats.categories.map { "\($0.id):\($0.count)" }
        let expectedRows = ["growth:1", "rest:1", "\(workout.id):1", "uncategorized:1"]
        if rows != expectedRows { return "customCategory: stats \(rows)" }
        guard let workoutRow = stats.categories.first(where: { $0.id == workout.id }),
              workoutRow.label == "운동", workoutRow.tintIndex == 6, workoutRow.systemImage == "dumbbell"
        else { return "customCategory: stats row" }

        // 7) 숨겨도 예전 기록·결산에는 그대로, 새 기록 고르기에서만 빠진다
        if reopened.setHidden(true, id: workout.id) != nil { return "customCategory: hide" }
        let hiddenRows = statistics().categories.map { "\($0.id):\($0.count)" }
        let hiddenItem = PraiseCategoryItem.resolve(category: nil, customCategoryID: workout.id, store: reopened)
        let hidden: [(String, Bool)] = [
            ("stats keep", hiddenRows == expectedRows),
            ("item keep", hiddenItem?.title == "운동" && hiddenItem?.isHidden == true && hiddenItem?.tintIndex == 6),
            ("picker drops", !PraiseCategoryItem.pickerItems(store: reopened).contains { $0.id == workout.id }),
            ("picker built-ins first", PraiseCategoryItem.pickerItems(store: reopened).prefix(6).map(\.id) == PraiseCategory.allCases.map(\.rawValue)),
            ("hidden duplicate", reopened.problem(with: "운동") == .duplicateHidden("운동")),
        ]
        if let failed = hidden.first(where: { !$0.1 }) { return "customCategory: hidden \(failed.0)" }
        // 숨기면 한 자리가 비어 새로 만들 수 있고, 다시 12개가 되면 숨긴 것을 다시 보이게 할 수 없다
        guard case .success = reopened.add(title: "새 분류", symbol: "gift", tint: 7) else { return "customCategory: add after hide" }
        if reopened.setHidden(false, id: workout.id) != .tooMany { return "customCategory: unhide over max" }

        // 8) 이름을 바꾸면 예전 기록도 새 이름으로 (기록에는 id 만 있다)
        guard case .success = reopened.update(id: workout.id, title: "걷기 운동", symbol: "figure.walk", tint: 1) else {
            return "customCategory: rename"
        }
        if PraiseCategoryItem.resolve(category: nil, customCategoryID: walk.customCategoryID, store: reopened)?.title != "걷기 운동" {
            return "customCategory: renamed item"
        }

        // 9) 기록 수정: 기본 → 나만의 카테고리로 바꾸면 기본은 비운다
        let memory = PraiseStore(repository: InMemoryPraiseRepository(), calendar: cal)
        guard memory.add(content: "바꿀 기록", category: .kindness),
              let original = memory.entries.first,
              memory.update(original, content: original.content, category: nil, customCategoryID: workout.id),
              let changed = memory.entries.first,
              changed.category == nil, changed.customCategoryID == workout.id,
              memory.update(changed, content: changed.content, category: .courage),
              let back = memory.entries.first, back.category == .courage, back.customCategoryID == nil
        else { return "customCategory: edit switch" }
        return nil
    }

    // MARK: - 1.2 앱 잠금

    /// 앱 잠금 순수 로직 (가짜 확인 결과): 켜기 → 백그라운드 → 잠김 → 열기 → 다시 켜기(재실행) → 끄기
    private static func appLockChecks() -> String? {
        let suite = "ppudut.selftest.appLock"
        guard let defaults = UserDefaults(suiteName: suite) else { return "appLock: defaults" }
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }

        let fake = AppLockAuthenticator(unavailableReason: { nil }, method: { .faceID }, authenticate: { _ in .success })
        let lock = AppLockManager(defaults: defaults, authenticator: fake, preview: false)
        var steps: [(String, Bool)] = []
        steps.append(("starts off", !lock.isEnabled && !lock.isLocked))
        lock.lockIfNeeded()
        steps.append(("off never locks", !lock.isLocked))
        lock.finishEnable(.cancelled)
        steps.append(("cancel keeps off", !lock.isEnabled && lock.message == nil))
        lock.finishEnable(.unavailable("no passcode"))
        steps.append(("unavailable keeps off", !lock.isEnabled && lock.message == "no passcode"))
        lock.finishEnable(.success)
        steps.append(("enable", lock.isEnabled && !lock.isLocked && lock.message == nil && defaults.bool(forKey: AppLockManager.enabledKey)))
        lock.lockIfNeeded()
        steps.append(("background locks", lock.isLocked))
        lock.finishUnlock(.cancelled)
        steps.append(("cancel stays locked", lock.isLocked))
        lock.finishUnlock(.failed("retry"))
        steps.append(("fail stays locked", lock.isLocked && lock.message == "retry"))
        lock.finishUnlock(.success)
        steps.append(("unlock", !lock.isLocked && lock.message == nil))

        let relaunched = AppLockManager(defaults: defaults, authenticator: fake, preview: false)
        steps.append(("relaunch starts locked", relaunched.isEnabled && relaunched.isLocked))
        relaunched.disable()
        steps.append(("disable", !relaunched.isEnabled && !relaunched.isLocked && !defaults.bool(forKey: AppLockManager.enabledKey)))
        relaunched.lockIfNeeded()
        steps.append(("disabled never locks", !relaunched.isLocked))

        let preview = AppLockManager(defaults: defaults, authenticator: fake, preview: true)
        steps.append(("preview locked but off", preview.isLocked && !preview.isEnabled && preview.isPreview))

        if let failed = steps.first(where: { !$0.1 }) { return "appLock: \(failed.0)" }
        return nil
    }
}

/// 자체 점검용 가짜 알림 창구 (메모리 안에서 예약만 기억한다)
private final class FakeReminderScheduler: ReminderScheduling {
    var status: UNAuthorizationStatus = .notDetermined
    var grantsOnRequest = true
    var authorizationRequests = 0
    var requests: [UNNotificationRequest] = []

    func authorizationStatus() async -> UNAuthorizationStatus { status }

    func requestAuthorization() async throws -> Bool {
        authorizationRequests += 1
        status = grantsOnRequest ? .authorized : .denied
        return grantsOnRequest
    }

    func add(_ request: UNNotificationRequest) async throws {
        requests.removeAll { $0.identifier == request.identifier }
        requests.append(request)
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) {
        requests.removeAll { identifiers.contains($0.identifier) }
    }

    func pendingRequests() async -> [UNNotificationRequest] { requests }
}
#endif
