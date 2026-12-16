import SwiftUI

/// 결산 화면: 주간 / 월간 / 연간 기록을 실제 데이터로 집계하고 그래프로 보여 준다.
/// 화살표로 지난 기간도 볼 수 있다. 기록이 없으면 빈 상태를 보여 준다 (예시 데이터 없음).
struct SummaryView: View {
    @Environment(PraiseStore.self) private var store
    @State private var period: SummaryPeriod = LaunchOptions.initialSummaryPeriod
    /// 0 = 이번 기간, -1 = 바로 앞 기간 …
    @State private var offset = 0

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

    /// 가장 오래된 기록보다 앞 기간으로는 가지 않는다.
    private var canGoBack: Bool {
        guard let interval, let oldest = store.entries.last?.createdAt else { return false }
        return oldest < interval.start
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

                    if let interval {
                        PeriodNavigator(
                            title: period.label(for: interval, calendar: store.calendar),
                            subtitle: period.relativeName(offset: offset),
                            canGoBack: canGoBack,
                            canGoForward: offset < 0,
                            onBack: { offset -= 1 },
                            onForward: { offset = min(0, offset + 1) }
                        )
                    }

                    if let statistics, !statistics.isEmpty {
                        content(statistics)
                    } else {
                        TCCard {
                            TCEmptyState(
                                systemImage: "chart.bar",
                                title: "\(periodName)에 남긴 뿌듯이 아직 없어요",
                                message: "뿌듯을 남기면 여기에서 그래프로 모아 볼 수 있어요."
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
