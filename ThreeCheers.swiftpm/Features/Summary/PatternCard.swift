import Charts
import SwiftUI

/// 나의 뿌듯 패턴: 요일별·시간대별로 언제 기록했는지 보여 준다.
/// 주간 결산에서는 요일별이 흐름 그래프와 같아서 시간대별만 보여 준다.
struct PatternCard: View {
    let statistics: PraiseStatistics
    let showsWeekdays: Bool

    private struct Bar: Identifiable {
        let id: Int
        let label: String
        let count: Int
    }

    private var weekdayBars: [Bar] {
        statistics.weekdayCounts.enumerated().map {
            Bar(id: $0.offset, label: PraiseStatistics.weekdayLabels[$0.offset], count: $0.element)
        }
    }

    private var timeBars: [Bar] {
        PraiseStatistics.TimeOfDay.allCases.map {
            Bar(id: $0.rawValue, label: $0.label, count: statistics.timeOfDayCounts[$0.rawValue])
        }
    }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.md) {
                Text("나의 뿌듯 패턴")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)

                if showsWeekdays {
                    section(
                        title: String(localized: "요일별", bundle: .l10n, locale: L10n.locale),
                        caption: statistics.topWeekdayIndex.map { String(localized: "\(PraiseStatistics.weekdayNames[$0])에 가장 많이 남겼어요", bundle: .l10n, locale: L10n.locale) },
                        bars: weekdayBars,
                        highlight: statistics.topWeekdayIndex
                    )
                }

                section(
                    title: String(localized: "시간대별", bundle: .l10n, locale: L10n.locale),
                    caption: statistics.topTimeOfDay.map { String(localized: "\($0.label)(\($0.hours))에 가장 많이 남겼어요", bundle: .l10n, locale: L10n.locale) },
                    bars: timeBars,
                    highlight: statistics.topTimeOfDay?.rawValue
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.pattern")
    }

    private func section(title: String, caption: String?, bars: [Bar], highlight: Int?) -> some View {
        let maxCount = bars.map(\.count).max() ?? 0

        return VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Spacer(minLength: TCSpacing.xs)
                if let caption {
                    Text(caption)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }

            Chart(bars) { bar in
                BarMark(
                    x: .value(String(localized: "구간", bundle: .l10n, locale: L10n.locale), bar.label),
                    y: .value(String(localized: "chart.cheers", defaultValue: "뿌듯", bundle: .l10n, locale: L10n.locale), bar.count)
                )
                .foregroundStyle(bar.id == highlight ? TCColor.chartBarHighlight : TCColor.chartBar)
                .cornerRadius(4)
                .accessibilityLabel(bar.label)
                .accessibilityValue("\(bar.count)개")
            }
            .chartYScale(domain: 0...max(maxCount, 1))
            .chartYAxis {
                AxisMarks(position: .leading, values: ChartTicks.integers(upTo: maxCount)) { _ in
                    AxisGridLine().foregroundStyle(TCColor.chartGrid)
                    AxisValueLabel()
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }
            .frame(height: 120)
        }
    }
}
