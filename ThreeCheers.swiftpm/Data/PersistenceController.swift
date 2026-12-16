import Foundation

/// 앱이 쓸 저장소를 고른다.
///
/// 1. 기본: SwiftData (기기에 저장)
/// 2. SwiftData 를 열지 못하면: 메모리 저장소로 대신 실행한다.
///    이 경우 홈·설정 화면에 "임시 저장" 안내가 자동으로 보이므로, 사용자가 저장되지 않는다는 사실을 알 수 있다.
enum PersistenceController {
    static func makeRepository() -> any PraiseRepository {
        guard FeatureFlags.persistentStorage else {
            return InMemoryPraiseRepository()
        }
        do {
            return try SwiftDataPraiseRepository()
        } catch {
            print("[ThreeCheers] SwiftData 저장소를 열지 못해 임시 저장으로 실행해요: \(error)")
            return InMemoryPraiseRepository()
        }
    }
}
