import SwiftUI
import WidgetKit

// 홈 화면 위젯 「뿌듯」 (WidgetKit 앱 확장). Swift Playgrounds 로는 만들 수 없고 Xcode 빌드에서만 들어간다.
// 앱이 App Group(group.com.ppudut.app) 폴더에 남긴 WidgetSnapshot 을 읽어 그린다.

struct PpudutEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct PpudutProvider: TimelineProvider {
    /// 위젯 갤러리 자리 표시: 기록이 없는 0개 화면 (예시 기록을 지어내지 않는다)
    func placeholder(in context: Context) -> PpudutEntry {
        PpudutEntry(date: .now, snapshot: .empty())
    }

    func getSnapshot(in context: Context, completion: @escaping (PpudutEntry) -> Void) {
        completion(entry(at: .now))
    }

    /// 지금 한 번 + 자정에 한 번 (날이 바뀌면 오늘 0개, 달이 바뀌면 새 달 정원). 기록이 바뀌면 앱이 다시 불러 준다.
    func getTimeline(in context: Context, completion: @escaping (Timeline<PpudutEntry>) -> Void) {
        let now = Date.now
        let calendar = Calendar.praise
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(3_600)
        completion(Timeline(entries: [entry(at: now), entry(at: midnight)], policy: .after(midnight)))
    }

    private func entry(at date: Date) -> PpudutEntry {
        let snapshot = (WidgetSnapshot.load() ?? .empty(now: date)).adjusted(to: date)
        // 앱에서 고른 테마로 그린다 (위젯 쪽에는 저장하지 않음)
        ThemeManager.shared.apply(AppTheme(rawValue: snapshot.themeRaw) ?? .lilac)
        return PpudutEntry(date: date, snapshot: snapshot)
    }
}

struct PpudutWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PpudutEntry

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                PpudutMediumWidgetView(snapshot: entry.snapshot)
            default:
                PpudutSmallWidgetView(snapshot: entry.snapshot, now: entry.date)
            }
        }
        .containerBackground(for: .widget) { PpudutWidgetBackground() }
        // 작은 위젯은 홈, 중간 위젯(정원)은 결산으로 연다
        .widgetURL(URL(string: family == .systemMedium ? "ppudut://summary" : "ppudut://home"))
    }
}

struct PpudutWidget: Widget {
    let kind = "PpudutWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PpudutProvider()) { entry in
            PpudutWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("뿌듯")
        .description("오늘의 뿌듯 개수와 이번 달 정원을 보여 줘요.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct PpudutWidgetBundle: WidgetBundle {
    init() {
        TCFontLoader.registerBundledFonts()
    }

    var body: some Widget {
        PpudutWidget()
    }
}
