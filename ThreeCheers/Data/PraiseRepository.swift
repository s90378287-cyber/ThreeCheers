import Foundation

/// 칭찬 기록 저장소 추상화.
///
/// 구현체
/// - `InMemoryPraiseRepository` : 현재 사용. 앱을 종료하면 기록이 사라진다.
/// - `SwiftDataPraiseRepository` : (추후) SwiftData 영구 저장
/// - CloudKit 동기화는 SwiftData의 ModelConfiguration(cloudKitDatabase:)로 붙이는 것을 우선 검토한다.
protocol PraiseRepository {
    /// 기록이 앱 종료 후에도 남는지 여부. UI 안내 문구에 사용한다.
    var isPersistent: Bool { get }

    func fetchAll() throws -> [PraiseEntry]
    func insert(_ entry: PraiseEntry) throws
    func update(_ entry: PraiseEntry) throws
    func delete(id: UUID) throws
}

enum PraiseRepositoryError: LocalizedError {
    case notFound

    var errorDescription: String? {
        switch self {
        case .notFound: return "기록을 찾을 수 없어요."
        }
    }
}
