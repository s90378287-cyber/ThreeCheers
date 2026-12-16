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
enum DebugSelfTest {
    static func runIfRequested() {
        guard UserDefaults.standard.bool(forKey: "runPersistenceSelfTest") else { return }
        let failure = persistenceRoundTrip()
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
}
#endif
