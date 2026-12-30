import Foundation

/// 칭찬 기록 저장소 추상화.
///
/// 구현체
/// - `InMemoryPraiseRepository` : 미리보기용, 또는 SwiftData 를 열지 못했을 때의 대체 저장소. 앱을 종료하면 기록이 사라진다.
/// - `SwiftDataPraiseRepository` : SwiftData 영구 저장 (기본)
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
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .notFound: return String(localized: "기록을 찾을 수 없어요.", bundle: .l10n, locale: L10n.locale)
        case .saveFailed: return String(localized: "기록을 저장하지 못했어요. 잠시 후 다시 시도해 주세요.", bundle: .l10n, locale: L10n.locale)
        }
    }
}
