import Foundation

/// iCloud 동기화 상태 (추후 CloudKit 으로 구현)
///
/// 구현 방향
/// - 1순위: SwiftData ModelConfiguration(cloudKitDatabase: .private("iCloud.<bundle id>"))
/// - Apple 개발자 계정, iCloud capability, CloudKit 컨테이너 설정 필요 → Mac/Xcode 에서만 가능
enum CloudSyncStatus: Equatable {
    case unavailable          // 기능 미구현 또는 iCloud 로그인 안 됨
    case idle
    case syncing
    case failed(String)
}

protocol CloudSyncService {
    var status: CloudSyncStatus { get }
    func refreshAccountStatus() async
}
