import Foundation

/// 메모리 저장소. 앱 실행 중에만 기록이 유지된다.
/// 처음에는 항상 비어 있다. (가짜 기록을 미리 넣지 않는다)
final class InMemoryPraiseRepository: PraiseRepository {
    private var storage: [UUID: PraiseEntry] = [:]

    var isPersistent: Bool { false }

    init(initialEntries: [PraiseEntry] = []) {
        for entry in initialEntries {
            storage[entry.id] = entry
        }
    }

    func fetchAll() throws -> [PraiseEntry] {
        storage.values.sorted { $0.createdAt > $1.createdAt }
    }

    func insert(_ entry: PraiseEntry) throws {
        storage[entry.id] = entry
    }

    func update(_ entry: PraiseEntry) throws {
        guard storage[entry.id] != nil else { throw PraiseRepositoryError.notFound }
        storage[entry.id] = entry
    }

    func delete(id: UUID) throws {
        guard storage.removeValue(forKey: id) != nil else { throw PraiseRepositoryError.notFound }
    }
}
