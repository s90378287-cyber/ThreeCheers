import Foundation
import SwiftData

/// SwiftData 저장소. 기록이 기기에 저장되어 앱을 종료해도 남는다.
///
/// - iCloud 동기화는 아직 끈다 (`cloudKitDatabase: .none`).
///   켤 때는 Apple 개발자 계정·iCloud 설정이 필요하다. (Services/Sync/CloudSyncService.swift 참고)
/// - 모든 변경은 바로 `save()` 한다. 저장에 실패하면 변경을 되돌리고 오류를 던진다.
final class SwiftDataPraiseRepository: PraiseRepository {
    private let container: ModelContainer
    private let context: ModelContext
    private let storedInMemoryOnly: Bool

    var isPersistent: Bool { !storedInMemoryOnly }

    /// - Parameters:
    ///   - storeURL: 저장 파일 위치. nil 이면 앱 기본 위치를 쓴다. (자체 점검용으로 임시 파일을 넘길 수 있다)
    ///   - inMemory: true 면 메모리에만 저장한다. (미리보기·점검용)
    init(storeURL: URL? = nil, inMemory: Bool = false) throws {
        let schema = Schema([PraiseRecord.self])
        let configuration: ModelConfiguration
        if let storeURL {
            configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        } else {
            if !inMemory {
                // 처음 설치했을 때 기본 저장 폴더(Application Support)가 아직 없으면
                // SwiftData 가 오류를 남기고 스스로 복구한다. 미리 만들어 깔끔하게 연다.
                try FileManager.default.createDirectory(
                    at: URL.applicationSupportDirectory,
                    withIntermediateDirectories: true
                )
            }
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        }
        container = try ModelContainer(for: schema, configurations: configuration)
        context = ModelContext(container)
        context.autosaveEnabled = false
        storedInMemoryOnly = inMemory && storeURL == nil
    }

    func fetchAll() throws -> [PraiseEntry] {
        let descriptor = FetchDescriptor<PraiseRecord>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(\.entry)
    }

    func insert(_ entry: PraiseEntry) throws {
        context.insert(PraiseRecord(entry: entry))
        try saveOrRollback()
    }

    func update(_ entry: PraiseEntry) throws {
        guard let record = try record(id: entry.id) else { throw PraiseRepositoryError.notFound }
        record.apply(entry)
        try saveOrRollback()
    }

    func delete(id: UUID) throws {
        guard let record = try record(id: id) else { throw PraiseRepositoryError.notFound }
        context.delete(record)
        try saveOrRollback()
    }

    // MARK: - 내부

    private func record(id: UUID) throws -> PraiseRecord? {
        var descriptor = FetchDescriptor<PraiseRecord>(
            predicate: #Predicate { $0.id == id }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func saveOrRollback() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw PraiseRepositoryError.saveFailed(error.localizedDescription)
        }
    }
}
