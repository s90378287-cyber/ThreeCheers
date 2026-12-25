import AppIntents
import SwiftUI
import WidgetKit

// 홈 화면 · 잠금 화면 위젯 「뿌듯」 (WidgetKit 앱 확장). Swift Playgrounds 로는 만들 수 없고 Xcode 빌드에서만 들어간다.
// 앱이 App Group(group.com.ppudut.app) 폴더에 남긴 WidgetSnapshot 을 읽어 그린다.
// 위젯 종류: 오늘의 뿌듯(작은·중간) · 빠른 뿌듯(중간) · 이달의 정원(작은·중간) · 잠금 화면(원형·사각형)

struct PpudutEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    /// 위젯 편집에서 고른 테마를 풀어 낸 실제 테마
    let theme: AppTheme
    let tap: WidgetTapTarget
    let chips: [QuickPraiseChip]
}

/// 위젯 종류마다 같은 방식으로 요약을 읽는다 (Config = 그 위젯의 '위젯 편집' 선택지)
struct PpudutProvider<Config: PpudutConfigIntent>: AppIntentTimelineProvider {
    typealias Intent = Config
    typealias Entry = PpudutEntry

    /// 위젯 갤러리 자리 표시: 기록이 없는 0개 화면 (예시 기록을 지어내지 않는다)
    func placeholder(in context: Context) -> PpudutEntry {
        PpudutEntry(date: .now, snapshot: .empty(), theme: .lilac, tap: .write,
                    chips: WidgetChipDefaults.chips(WidgetChipDefaults.ids, available: QuickPraiseChip.builtIns))
    }

    func snapshot(for configuration: Config, in context: Context) async -> PpudutEntry {
        entry(at: .now, configuration: configuration)
    }

    /// 지금 한 번 + 자정에 한 번 (날이 바뀌면 오늘 0개, 달이 바뀌면 새 달 정원). 기록이 바뀌면 앱이 다시 불러 준다.
    func timeline(for configuration: Config, in context: Context) async -> Timeline<PpudutEntry> {
        let now = Date.now
        let calendar = Calendar.praise
        let midnight = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(3_600)
        return Timeline(entries: [entry(at: now, configuration: configuration), entry(at: midnight, configuration: configuration)],
                        policy: .after(midnight))
    }

    private func entry(at date: Date, configuration: Config) -> PpudutEntry {
        let snapshot = (WidgetSnapshot.load() ?? .empty(now: date)).adjusted(to: date)
        let theme = configuration.themeOption.choice.resolved(appThemeRaw: snapshot.themeRaw)
        let chipIDs = configuration.chipIDs.isEmpty ? WidgetChipDefaults.ids : configuration.chipIDs
        // 앱에서 직접 만든·숨긴·고친 칩을 반영한다 (App Group 칩 목록을 새로 읽음)
        let available = QuickChipStore().visibleChips
        return PpudutEntry(date: date, snapshot: snapshot, theme: theme,
                           tap: configuration.tapOption.target,
                           chips: WidgetChipDefaults.chips(chipIDs, available: available))
    }
}

// MARK: - 오늘의 뿌듯

struct PpudutTodayWidget: Widget {
    /// 처음 만든 위젯의 kind 를 이어 쓴다 (이미 추가한 위젯이 사라지지 않게)
    let kind = "PpudutWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: TodayWidgetIntent.self, provider: PpudutProvider<TodayWidgetIntent>()) { entry in
            PpudutTodayEntryView(entry: entry)
        }
        .configurationDisplayName("오늘의 뿌듯")
        .description("오늘 남긴 뿌듯 개수와 오늘의 기록 3줄을 보여 줘요.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct PpudutTodayEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PpudutEntry

    var body: some View {
        Group {
            if family == .systemMedium {
                PpudutTodayLinesView(snapshot: entry.snapshot, theme: entry.theme)
            } else {
                PpudutTodaySmallView(snapshot: entry.snapshot, theme: entry.theme, now: entry.date)
            }
        }
        .containerBackground(for: .widget) { PpudutWidgetBackground(theme: entry.theme) }
        .widgetURL(entry.tap.url)
        // 앱의 설정 > 언어 / Language 에서 고른 언어로 그린다 (App Group 의 같은 값)
        .environment(\.locale, L10n.locale)
    }
}

// MARK: - 빠른 뿌듯

struct PpudutQuickWidget: Widget {
    let kind = "PpudutQuickWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: QuickWidgetIntent.self, provider: PpudutProvider<QuickWidgetIntent>()) { entry in
            PpudutQuickWidgetView(snapshot: entry.snapshot, theme: entry.theme, chips: entry.chips) { chip in
                Button(intent: QuickPraiseIntent(chipID: chip.id)) {
                    PpudutChipLabel(chip: chip, theme: entry.theme)
                }
                .buttonStyle(.plain)
            }
            .containerBackground(for: .widget) { PpudutWidgetBackground(theme: entry.theme) }
            .widgetURL(entry.tap.url)
            // 앱의 설정 > 언어 / Language 에서 고른 언어로 그린다 (App Group 의 같은 값)
            .environment(\.locale, L10n.locale)
        }
        .configurationDisplayName("빠른 뿌듯")
        .description("칩을 누르면 앱을 열지 않고 바로 오늘의 뿌듯으로 남겨요.")
        .supportedFamilies([.systemMedium])
    }
}

// MARK: - 이달의 정원

struct PpudutGardenWidget: Widget {
    let kind = "PpudutGardenWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: GardenWidgetIntent.self, provider: PpudutProvider<GardenWidgetIntent>()) { entry in
            PpudutGardenEntryView(entry: entry)
        }
        .configurationDisplayName("이달의 정원")
        .description("이번 달의 꽃과 정원을 보여 줘요.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct PpudutGardenEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PpudutEntry

    var body: some View {
        Group {
            if family == .systemMedium {
                PpudutGardenMediumView(snapshot: entry.snapshot, theme: entry.theme)
            } else {
                PpudutGardenSmallView(snapshot: entry.snapshot, theme: entry.theme)
            }
        }
        .containerBackground(for: .widget) { PpudutWidgetBackground(theme: entry.theme) }
        .widgetURL(entry.tap.url)
        // 앱의 설정 > 언어 / Language 에서 고른 언어로 그린다 (App Group 의 같은 값)
        .environment(\.locale, L10n.locale)
    }
}

// MARK: - 잠금 화면

struct PpudutLockWidget: Widget {
    let kind = "PpudutLockWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: LockWidgetIntent.self, provider: PpudutProvider<LockWidgetIntent>()) { entry in
            PpudutLockEntryView(entry: entry)
        }
        .configurationDisplayName("오늘의 뿌듯")
        .description("잠금 화면에서 오늘의 뿌듯 개수를 봐요.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular])
    }
}

struct PpudutLockEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PpudutEntry

    var body: some View {
        Group {
            if family == .accessoryCircular {
                ZStack {
                    AccessoryWidgetBackground()
                    PpudutLockCircularView(snapshot: entry.snapshot)
                        .widgetAccentable()
                }
            } else {
                PpudutLockRectangularView(snapshot: entry.snapshot)
                    .widgetAccentable()
            }
        }
        .containerBackground(for: .widget) { Color.clear }
        .widgetURL(entry.tap.url)
        // 앱의 설정 > 언어 / Language 에서 고른 언어로 그린다 (App Group 의 같은 값)
        .environment(\.locale, L10n.locale)
    }
}

@main
struct PpudutWidgetBundle: WidgetBundle {
    init() {
        TCFontLoader.registerBundledFonts()
    }

    var body: some Widget {
        PpudutTodayWidget()
        PpudutQuickWidget()
        PpudutGardenWidget()
        PpudutLockWidget()
    }
}
