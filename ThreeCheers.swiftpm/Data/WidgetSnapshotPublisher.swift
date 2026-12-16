import Foundation
import WidgetKit

/// 기록이나 테마가 바뀌면 위젯 요약(`WidgetSnapshot`)을 App Group 폴더에 남기고 위젯을 새로 그리게 한다.
/// App Group 이 없는 빌드(Swift Playgrounds·서명 없는 시뮬레이터 빌드)에서는 조용히 넘어간다.
@MainActor
enum WidgetSnapshotPublisher {
    private static var lastPublished: WidgetSnapshot?

    /// 마지막으로 남긴 결과 (설정의 위젯 미리보기가 상태를 보여 줄 때 쓴다)
    private(set) static var lastResult: String = "아직 위젯 요약을 남기지 않았어요"

    static func publish(entries: [PraiseEntry], theme: AppTheme, now: Date = .now, calendar: Calendar = .praise) {
        let snapshot = WidgetSnapshot.make(entries: entries, themeRaw: theme.rawValue,
                                           flower: MonthFlowerSeedStore.shared.flower(for: now, now: now),
                                           now: now, calendar: calendar)
        var comparable = snapshot
        comparable.generatedAt = lastPublished?.generatedAt ?? snapshot.generatedAt
        if comparable == lastPublished { return }
        lastPublished = snapshot
        do {
            if try snapshot.save() {
                lastResult = "위젯 요약을 남겼어요 (오늘 \(snapshot.todayCount)개 · 이번 달 \(snapshot.recordedDays)일)"
                WidgetCenter.shared.reloadAllTimelines()
            } else {
                lastResult = "App Group 폴더를 쓸 수 없는 빌드예요"
            }
        } catch {
            lastResult = "위젯 요약을 남기지 못했어요"
        }
        #if DEBUG
        print("[widget] \(lastResult)")
        #endif
    }

    /// 요약은 그대로지만 위젯을 다시 그려야 할 때 (빠른 칩 목록이 바뀜 등)
    static func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// 이 앱 안에 위젯 확장(PpudutWidget.appex)이 들어 있는지
    static var isWidgetEmbedded: Bool {
        guard let plugIns = Bundle.main.builtInPlugInsURL,
              let items = try? FileManager.default.contentsOfDirectory(atPath: plugIns.path)
        else { return false }
        return items.contains { $0.hasPrefix("PpudutWidget") && $0.hasSuffix(".appex") }
    }
}
