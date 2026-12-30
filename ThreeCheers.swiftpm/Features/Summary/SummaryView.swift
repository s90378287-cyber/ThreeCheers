import SwiftUI

/// 결산 화면: 주간 / 월간 / 분기 / 연간 기록을 실제 데이터로 집계하고 그래프로 보여 준다.
/// 맨 위에는 주간·월간이면 「한 달 뿌듯 정원」, 분기·연간이면 「나에게 주는 꽃다발」을 둔다.
/// 화살표로 지난 기간도 볼 수 있다. 기록이 없으면 빈 상태를 보여 준다 (예시 데이터 없음).
struct SummaryView: View {
    @Environment(PraiseStore.self) private var store
    @State private var period: SummaryPeriod = LaunchOptions.initialSummaryPeriod
    /// 0 = 이번 기간, -1 = 바로 앞 기간 …
    @State private var offset = 0
    /// 꽃다발 선물 / 올해의 뿌듯 카드 시트
    @State private var shareSheet: ShareSheetKind?

    private enum ShareSheetKind: String, Identifiable {
        case bouquet, yearCard
        var id: String { rawValue }
    }

    private var interval: DateInterval? {
        period.interval(offset: offset, calendar: store.calendar)
    }

    private var statistics: PraiseStatistics? {
        guard let interval else { return nil }
        return PraiseStatistics(
            entries: store.entries,
            interval: interval,
            granularity: period.granularity,
            calendar: store.calendar
        )
    }

    /// 지난 기간은 최근 1년(52주 · 12달 · 1년)까지는 언제나 볼 수 있고 (지난달 정원 보기 등),
    /// 그보다 앞은 가장 오래된 기록이 있는 기간까지만 간다.
    private var canGoBack: Bool {
        let recentLimit: Int
        switch period {
        case .week: recentLimit = 52
        case .month: recentLimit = 12
        case .quarter: recentLimit = 4
        case .year: recentLimit = 1
        }
        if offset > -recentLimit { return true }
        guard let interval, let oldest = store.entries.last?.createdAt else { return false }
        return oldest < interval.start
    }

    /// 연간에만 「올해의 뿌듯 카드 만들기」
    private var yearCardAction: (() -> Void)? {
        guard period == .year else { return nil }
        return { shareSheet = .yearCard }
    }

    /// 정원에 보여 줄 달 (주간·월간: 기간이 시작하는 달, 연간: 가장 많이 핀 달)
    private func gardenMonth(for interval: DateInterval) -> Date {
        PraiseGarden.month(
            for: period,
            interval: interval,
            busiestMonthStart: period == .year ? statistics?.busiestBucket?.start : nil,
            calendar: store.calendar
        )
    }

    /// "올해", "작년", "2024년" / "이번 주", "12월 6일 ~ 12월 12일"
    private var periodName: String {
        guard let interval else { return period.title }
        return period.relativeName(offset: offset) ?? period.label(for: interval, calendar: store.calendar)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    header

                    Picker("기간", selection: $period) {
                        ForEach(SummaryPeriod.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: period) { _, _ in offset = 0 }
                    // 위젯 '이달의 정원'으로 열면 이번 달 정원(월간)을 보여 준다
                    .onChange(of: AppRouter.shared.gardenRequests, initial: true) { _, _ in
                        if AppRouter.shared.takeGardenRequest() {
                            period = .month
                            offset = 0
                        }
                    }

                    if let interval {
                        PeriodNavigator(
                            title: period.label(for: interval, calendar: store.calendar),
                            subtitle: period.relativeName(offset: offset),
                            canGoBack: canGoBack,
                            canGoForward: offset < 0,
                            onBack: { offset -= 1 },
                            onForward: { offset = min(0, offset + 1) }
                        )

                        if period.showsBouquet {
                            // 나에게 주는 꽃다발: 그 기간 달마다의 꽃을 모은다
                            let bouquet = PraiseBouquet(interval: interval, entries: store.entries, calendar: store.calendar)
                            BouquetCard(
                                bouquet: bouquet,
                                title: PraiseBouquet.title(isYear: period == .year, start: interval.start, calendar: store.calendar),
                                onGift: { shareSheet = .bouquet },
                                onYearCard: yearCardAction
                            )
                        } else {
                            // 한 달 뿌듯 정원: 기록이 없는 달에도 흙·새싹 정원으로 보여 준다.
                            // 정원은 그 달 전체를 그리므로 기간 기록이 아니라 전체 기록에서 그 달 것을 센다.
                            let month = gardenMonth(for: interval)
                            PraiseGardenCard(
                                month: month,
                                flower: PraiseGarden.seededFlower(for: month),
                                spots: PraiseGarden.spots(for: month, entries: store.entries, calendar: store.calendar),
                                calendar: store.calendar
                            )
                        }
                    }

                    if let statistics, !statistics.isEmpty {
                        content(statistics)
                    } else {
                        TCCard {
                            TCEmptyState(
                                systemImage: "chart.bar",
                                title: String(localized: "\(periodName)에 남긴 뿌듯이 아직 없어요", bundle: .l10n, locale: L10n.locale),
                                message: String(localized: "뿌듯을 남기면 여기에서 그래프로 모아 볼 수 있어요.", bundle: .l10n, locale: L10n.locale)
                            )
                        }
                    }
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
                .padding(.bottom, TCSpacing.xl)
            }
            .tcScreenBackground()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $shareSheet) { kind in
                switch kind {
                case .bouquet: bouquetGiftSheet
                case .yearCard: yearCardSheet
                }
            }
        }
    }

    /// 올해의 뿌듯 카드 (1080 × 1920) 미리보기 → 사진 저장 / 공유
    @ViewBuilder
    private var yearCardSheet: some View {
        if let interval, let statistics {
            let card = YearPraiseCard(statistics: statistics)
            let bouquet = PraiseBouquet(interval: interval, entries: store.entries, calendar: store.calendar)
            ShareImageSheet(
                title: String(localized: "올해의 뿌듯 카드", bundle: .l10n, locale: L10n.locale),
                shareTitle: String(localized: "\(String(card.year))년 올해의 뿌듯 카드", bundle: .l10n, locale: L10n.locale),
                imageDescription: card.spokenSummary,
                exportName: "zz-share-year-card-\(ThemeManager.shared.selected.rawValue)",
                cardSize: YearPraiseCardView.size
            ) {
                YearPraiseCardView(card: card, bouquet: bouquet)
            }
        }
    }

    /// 꽃다발 카드 (1080 × 1350) 미리보기 → 사진 저장 / 공유
    @ViewBuilder
    private var bouquetGiftSheet: some View {
        if let interval {
            let bouquet = PraiseBouquet(interval: interval, entries: store.entries, calendar: store.calendar)
            let title = PraiseBouquet.title(isYear: period == .year, start: interval.start, calendar: store.calendar)
            ShareImageSheet(
                title: String(localized: "꽃다발 선물하기", bundle: .l10n, locale: L10n.locale),
                shareTitle: title,
                imageDescription: String(localized: "\(title) 카드. 뿌듯 \(bouquet.total)개, 꽃 \(bouquet.bloomCount)송이", bundle: .l10n, locale: L10n.locale),
                exportName: "zz-share-bouquet-\(period.rawValue)-\(ThemeManager.shared.selected.rawValue)",
                cardSize: BouquetShareCard.size
            ) {
                BouquetShareCard(bouquet: bouquet, title: title)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("SUMMARY")
                .font(TCFont.eyebrow)
                .tracking(TCFont.eyebrowTracking)
                .foregroundStyle(TCColor.accent)
            Text("나의 뿌듯 결산")
                .font(TCFont.display)
                .foregroundStyle(TCColor.ink)
        }
    }

    @ViewBuilder
    private func content(_ statistics: PraiseStatistics) -> some View {
        if period == .year {
            YearHighlightsCard(statistics: statistics, yearName: periodName)
        }

        SummaryStatsGrid(statistics: statistics)

        // 가장 많이 한 뿌듯 Top 3 (이번 주 / 이번 달 / 올해)
        let ranking = PraiseRanking.top(3, from: statistics.entries)
        if !ranking.isEmpty {
            RankingCard(items: ranking, periodName: periodName)
        }

        TrendChartCard(statistics: statistics, period: period)

        if period == .year {
            YearHeatmapCard(statistics: statistics, calendar: store.calendar)
        }

        CategoryBreakdownCard(statistics: statistics)

        PatternCard(statistics: statistics, showsWeekdays: period != .week)
    }
}

#Preview("결산 - 빈 상태") {
    SummaryView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
}
