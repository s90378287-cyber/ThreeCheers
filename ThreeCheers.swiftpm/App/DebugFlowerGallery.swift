#if DEBUG
import SwiftUI

/// DEBUG 전용 꽃 그림 모음 (`-renderFlowerGallery YES`).
///
/// 자동 사용 테스트가 실행 환경 변수 `PPUDUT_EXPORT_DIR` 로 폴더를 주면, 라일락·연핑크·연두 테마마다
/// 24종 꽃의 단계(0·1·2·3·5개), 꽃머리 확대, 한 달 정원, 분기·연간 꽃다발, 꽃다발 카드, 올해의 뿌듯 카드를 PNG 로 남긴다.
/// 그림용 예시 개수(`GalleryFixtures`)는 메모리에서만 쓰고 저장하지 않으며, 앱의 기록 화면에는 절대 나오지 않는다.
/// 테마는 저장하지 않고 이번 실행에서만 바꾼다 (사용자 선택·다른 테스트에 영향 없음).
struct DebugFlowerGallery: View {
    @State private var written: [String] = []
    @State private var finished = false

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.sm) {
            Text("꽃 그림 모음 (DEBUG)")
                .font(TCFont.title)
            Text(finished ? "그림 \(written.count)장을 남겼어요" : "그리는 중이에요")
                .font(TCFont.body)
                .accessibilityIdentifier("gallery.status")
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(written, id: \.self) { Text($0).font(TCFont.micro) }
                }
            }
        }
        .padding(TCSpacing.md)
        .task { await renderAll() }
    }

    @MainActor
    private func renderAll() async {
        let original = ThemeManager.shared.selected
        for theme in [AppTheme.lilac, .pink, .mint] {
            ThemeManager.shared.apply(theme)
            let name = theme.rawValue
            render(FlowerStagesSheet(), name: "g1-flowers-\(name)")
            render(FlowerHeadsSheet(), name: "g2-heads-\(name)")
            render(GalleryCardFrame { PraiseGardenCard(
                month: GalleryFixtures.december,
                flower: PraiseGarden.flower(for: GalleryFixtures.december, calendar: GalleryFixtures.calendar),
                spots: PraiseGarden.spots(for: GalleryFixtures.december, entries: GalleryFixtures.gardenEntries,
                                          calendar: GalleryFixtures.calendar),
                calendar: GalleryFixtures.calendar,
                now: GalleryFixtures.now
            ) }, name: "g3-garden-\(name)")
            render(GalleryCardFrame { BouquetCard(
                bouquet: GalleryFixtures.quarterBouquet,
                title: PraiseBouquet.title(isYear: false, start: GalleryFixtures.quarter.start, calendar: GalleryFixtures.calendar),
                onGift: {}
            ) }, name: "g4-bouquet-quarter-\(name)")
            render(GalleryCardFrame { BouquetCard(
                bouquet: GalleryFixtures.yearBouquet,
                title: PraiseBouquet.title(isYear: true, start: GalleryFixtures.year.start, calendar: GalleryFixtures.calendar),
                onGift: {}
            ) }, name: "g5-bouquet-year-\(name)")
            render(GalleryCardFrame { BouquetCard(
                bouquet: GalleryFixtures.emptyBouquet,
                title: PraiseBouquet.title(isYear: false, start: GalleryFixtures.emptyQuarter.start, calendar: GalleryFixtures.calendar),
                onGift: {}
            ) }, name: "g6-bouquet-empty-\(name)")
            render(BouquetShareCard(
                bouquet: GalleryFixtures.yearBouquet,
                title: PraiseBouquet.title(isYear: true, start: GalleryFixtures.year.start, calendar: GalleryFixtures.calendar)
            ), name: "g7-bouquet-card-\(name)", scale: 3)
            render(YearPraiseCardView(card: GalleryFixtures.yearCard, bouquet: GalleryFixtures.yearBouquet),
                   name: "g8-year-card-\(name)", scale: 3)
            render(YearPraiseCardView(card: GalleryFixtures.emptyYearCard, bouquet: GalleryFixtures.emptyYearBouquet),
                   name: "g9-year-card-empty-\(name)", scale: 3)
            render(BouquetRichnessSheet(), name: "g10-bouquet-richness-\(name)")
            render(WidgetKindsSheet(theme: theme), name: "g11-widgets-\(name)")
            await Task.yield()
        }
        ThemeManager.shared.apply(original)
        finished = true
        print("GALLERY done \(written.count)")
    }

    @MainActor
    private func render<Content: View>(_ content: Content, name: String, scale: CGFloat = 2) {
        let renderer = ImageRenderer(content: content.environment(\.locale, Locale(identifier: "ko_KR")))
        renderer.scale = scale
        renderer.isOpaque = true
        guard let image = renderer.uiImage else {
            written.append("\(name): 그리지 못했어요")
            return
        }
        let size = "\(Int(image.size.width * image.scale))x\(Int(image.size.height * image.scale))"
        written.append(DebugExport.write(image, name: name) ? "\(name) \(size)" : "\(name) \(size) (파일 없음)")
    }
}

/// 결산 카드를 화면 너비(393pt) 그대로 바탕 위에 둔다
private struct GalleryCardFrame<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(TCSpacing.screenHorizontal)
            .frame(width: 393)
            .background(TCColor.background)
    }
}

/// 24종 × (0 · 1 · 2 · 3 · 5개) 정원 칸
private struct FlowerStagesSheet: View {
    private let counts = [0, 1, 2, 3, 5]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
                Text("\(ThemeManager.shared.selected.title) 테마").font(TCFont.headline).frame(width: 84, alignment: .leading)
                ForEach(counts, id: \.self) { count in
                    Text("\(count)개").font(TCFont.caption).frame(width: 64)
                }
            }
            ForEach(GardenFlower.allCases) { flower in
                HStack(spacing: 0) {
                    Text(flower.label).font(TCFont.caption).foregroundStyle(TCColor.ink).frame(width: 84, alignment: .leading)
                    ForEach(counts, id: \.self) { count in
                        GardenPlotView(flower: flower, count: count, seed: count + 1)
                            .frame(width: 46, height: 40)
                            .scaleEffect(1.3)
                            .frame(width: 64, height: 56)
                            .background(RoundedRectangle(cornerRadius: 8).fill(TCFlowerPalette.garden().ground))
                    }
                }
            }
        }
        .padding(TCSpacing.md)
        .background(TCColor.background)
    }
}

/// 꽃머리 확대 (굵은 선·얼굴 확인용)
private struct FlowerHeadsSheet: View {
    var body: some View {
        let flowers = GardenFlower.allCases
        VStack(spacing: TCSpacing.sm) {
            ForEach(0..<(flowers.count / 4), id: \.self) { row in
                HStack(spacing: TCSpacing.sm) {
                    ForEach(flowers[(row * 4)..<(row * 4 + 4)]) { flower in
                        VStack(spacing: 4) {
                            FlowerHeadView(flower: flower)
                                .frame(width: 110, height: 110)
                            Text(flower.label).font(TCFont.caption).foregroundStyle(TCColor.ink)
                        }
                    }
                }
            }
        }
        .padding(TCSpacing.md)
        .background(TCFlowerPalette.garden().paper)
    }
}

/// 꽃다발 풍성함 비교: 분기 · 연간 각각 뿌듯 4 · 17 · 50 · 100개
private struct BouquetRichnessSheet: View {
    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.sm) {
            row(title: "분기", bouquets: GalleryFixtures.richQuarter)
            row(title: "연간", bouquets: GalleryFixtures.richYear)
        }
        .padding(TCSpacing.md)
        .background(TCFlowerPalette.garden().paper)
    }

    private func row(title: String, bouquets: [PraiseBouquet]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(title) 꽃다발").font(TCFont.headline).foregroundStyle(TCColor.ink)
            HStack(alignment: .top, spacing: TCSpacing.sm) {
                ForEach(Array(bouquets.enumerated()), id: \.offset) { _, bouquet in
                    VStack(spacing: 2) {
                        TCBouquetView(bouquet: bouquet)
                            .frame(width: 220)
                        Text("뿌듯 \(bouquet.total)개 · \(bouquet.bloomCount)송이").font(TCFont.caption).foregroundStyle(TCColor.ink)
                        Text(PraiseBouquetText.stages(bouquet)).font(TCFont.micro).foregroundStyle(TCColor.inkSecondary)
                    }
                }
            }
        }
    }
}

/// 위젯 종류 모음 (위젯 편집에서 고른 테마로): 작은 2 · 중간 3 · 잠금 화면 2
private struct WidgetKindsSheet: View {
    let theme: AppTheme

    var body: some View {
        let snapshot = GalleryFixtures.widgetSnapshot
        VStack(alignment: .leading, spacing: TCSpacing.sm) {
            Text("위젯 · \(theme.title)").font(TCFont.headline).foregroundStyle(TCColor.ink)
            HStack(spacing: TCSpacing.sm) {
                frame(width: 158) { PpudutTodaySmallView(snapshot: snapshot, theme: theme, now: GalleryFixtures.now) }
                frame(width: 158) { PpudutGardenSmallView(snapshot: snapshot, theme: theme) }
            }
            frame(width: 338) { PpudutTodayLinesView(snapshot: snapshot, theme: theme) }
            frame(width: 338) {
                PpudutQuickWidgetView(snapshot: snapshot, theme: theme,
                                      chips: WidgetChipDefaults.chips(["water", "kind", "learn"], available: QuickPraiseChip.builtIns)) { chip in
                    PpudutChipLabel(chip: chip, theme: theme)
                }
            }
            frame(width: 338) { PpudutGardenMediumView(snapshot: snapshot, theme: theme) }
            HStack(spacing: TCSpacing.sm) {
                PpudutLockCircularView(snapshot: snapshot)
                    .frame(width: 72, height: 72)
                    .background(Circle().fill(Color.white.opacity(0.16)))
                PpudutLockRectangularView(snapshot: snapshot)
                    .frame(width: 170, height: 72)
            }
            .padding(TCSpacing.sm)
            .environment(\.colorScheme, .dark)
            .background(RoundedRectangle(cornerRadius: 18).fill(TCColor.ink))
        }
        .padding(TCSpacing.md)
        .frame(width: 380)
        .background(TCFlowerPalette.garden(theme: theme).paper)
    }

    private func frame<Content: View>(width: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .frame(width: width, height: 158)
            .background(PpudutWidgetBackground(theme: theme))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// 그림 모음 전용 예시 개수. 메모리에서만 쓰고 저장하지 않는다.
private enum GalleryFixtures {
    static let calendar = Calendar.praise

    static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
    }

    static let now = date(2026, 12, 16)
    static let december = date(2026, 12, 1)
    static let quarter = SummaryPeriod.quarter.interval(offset: 0, calendar: calendar, now: now)!
    static let emptyQuarter = SummaryPeriod.quarter.interval(offset: -3, calendar: calendar, now: now)!
    static let year = SummaryPeriod.year.interval(offset: 0, calendar: calendar, now: now)!

    /// (월, 일, 개수)
    static func entries(_ items: [(Int, Int, Int)], year: Int = 2026) -> [PraiseEntry] {
        items.flatMap { item in
            (0..<item.2).map { _ in PraiseEntry(content: "그림 예시", createdAt: date(year, item.0, item.1)) }
        }
    }

    /// 12월: 0 · 1 · 2 · 3 · 4 · 6개 날이 섞인 정원
    static let gardenEntries = entries([(12, 1, 1), (12, 2, 2), (12, 3, 3), (12, 5, 4), (12, 8, 6), (12, 9, 1),
                                        (12, 12, 2), (12, 15, 3), (12, 16, 5)])

    /// 4분기: 10월 많이(14) · 11월 조금(3) · 12월 0개
    static let quarterBouquet = PraiseBouquet(
        interval: quarter,
        entries: entries([(10, 3, 5), (10, 12, 4), (10, 20, 5), (11, 7, 2), (11, 21, 1)]),
        calendar: calendar,
        now: now,
        flowerFor: PraiseBouquet.legacyFlowers(calendar)
    )

    /// 2026년: 달마다 다른 개수, 0개인 달 3번
    static let yearBouquet = PraiseBouquet(
        interval: year,
        entries: yearEntries,
        calendar: calendar,
        now: now,
        flowerFor: PraiseBouquet.legacyFlowers(calendar)
    )

    static let emptyBouquet = PraiseBouquet(interval: emptyQuarter, entries: [], calendar: calendar, now: now, flowerFor: PraiseBouquet.legacyFlowers(calendar))

    static let yearEntries = entries([(1, 5, 5), (3, 2, 8), (4, 9, 2), (5, 1, 12), (7, 7, 3), (8, 8, 1), (9, 9, 6),
                                      (11, 11, 9), (12, 12, 4)])

    static let yearCard = YearPraiseCard(statistics: PraiseStatistics(
        entries: yearEntries, interval: year, granularity: .month, calendar: calendar, now: now
    ))

    /// 하루 개수를 섞어(1 · 3 · 2 · 1 · 4 · 1 · 2 · 3 · 1 · 5 · 2 · 1) 여러 달·날에 total 개를 나눈다
    static func spread(_ total: Int, months: [Int]) -> [PraiseEntry] {
        let pattern = [1, 3, 2, 1, 4, 1, 2, 3, 1, 5, 2, 1]
        var items: [(Int, Int, Int)] = []
        var left = total
        var index = 0
        while left > 0 {
            let count = min(pattern[index % pattern.count], left)
            let month = months[index % months.count]
            items.append((month, 1 + (index / months.count) % 28, count))
            left -= count
            index += 1
        }
        return entries(items)
    }

    static let richQuarter = [4, 17, 50, 100].map {
        PraiseBouquet(interval: quarter, entries: spread($0, months: $0 < 10 ? [10] : [10, 11, 12]), calendar: calendar, now: now, flowerFor: PraiseBouquet.legacyFlowers(calendar))
    }
    static let richYear = [4, 17, 50, 100].map {
        PraiseBouquet(interval: year, entries: spread($0, months: $0 < 10 ? [3, 7] : [1, 2, 3, 5, 6, 8, 9, 10, 11, 12]),
                      calendar: calendar, now: now, flowerFor: PraiseBouquet.legacyFlowers(calendar))
    }

    /// 위젯 그림용 요약 (12월 정원 예시 + 오늘 문장 3줄)
    static let widgetSnapshot: WidgetSnapshot = {
        var snapshot = WidgetSnapshot.make(entries: gardenEntries, themeRaw: "lilac", flower: .forgetMeNot,
                                           now: now, calendar: calendar)
        snapshot.todayTexts = ["물 한 잔 마심", "친절했음", "그림 예시 문장이에요"]
        return snapshot
    }()

    static let lastYear = SummaryPeriod.year.interval(offset: -1, calendar: calendar, now: now)!
    static let emptyYearBouquet = PraiseBouquet(interval: lastYear, entries: [], calendar: calendar, now: now, flowerFor: PraiseBouquet.legacyFlowers(calendar))
    static let emptyYearCard = YearPraiseCard(statistics: PraiseStatistics(
        entries: [], interval: lastYear, granularity: .month, calendar: calendar, now: now
    ))
}
#endif
