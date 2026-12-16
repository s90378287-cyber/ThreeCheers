import SwiftUI

/// 칭찬셋 앱 진입점.
@main
struct ThreeCheersApp: App {
    /// 기본은 SwiftData(기기에 저장). 열지 못하면 임시 저장으로 대신 실행한다.
    @State private var store = PraiseStore(repository: PersistenceController.makeRepository())

    init() {
        #if DEBUG
        DebugSelfTest.runIfRequested()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
                .tint(TCColor.lavenderDeep)
                // 다크 모드 대응 전까지 라이트 모드로 고정
                .preferredColorScheme(.light)
        }
    }
}
