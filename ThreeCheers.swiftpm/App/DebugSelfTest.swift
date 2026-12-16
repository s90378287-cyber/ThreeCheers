import Foundation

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
        let failure = persistenceRoundTrip() ?? statisticsChecks() ?? pastPraiseChecks()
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
}
#endif
