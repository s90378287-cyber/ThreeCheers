import SwiftUI

/// 칭찬셋 앱 진입점.
@main
struct ThreeCheersApp: App {
    /// 현재는 메모리 저장소. SwiftData 도입 시 이 한 줄만 교체한다.
    @State private var store = PraiseStore(repository: InMemoryPraiseRepository())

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
