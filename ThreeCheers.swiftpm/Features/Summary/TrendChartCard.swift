import Charts
import SwiftUI

/// 기간 안의 흐름 막대 그래프: 주간·월간·분기는 날별, 연간은 달별.
/// 가장 많이 기록한 막대는 진한 라벤더로 강조한다.
struct TrendChartCard: View {
    let statistics: PraiseStatistics
    let period: SummaryPeriod

    private var title: String {
        switch period {
        case .week: return String(localized: "하루하루의 뿌듯", bundle: .l10n, locale: L10n.locale)
        case .month: return String(localized: "날짜별 뿌듯", bundle: .l10n, locale: L10n.locale)
        case .quarter: return String(localized: "석 달의 뿌듯", bundle: .l10n, locale: L10n.locale)
        case .year: return String(localized: "달별 뿌듯", bundle: .l10n, locale: L10n.locale)
        }
    }

    private var unit: Calendar.Component {
        statistics.granularity == .day ? .day : .month
    }

    private var maxCount: Int {
        statistics.buckets.map(\.count).max() ?? 0
    }

    private var busiestStart: Date? { statistics.busiestBucket?.start }

    private var summaryLine: String? {
        guard let busiest = statistics.busiestBucket else { return nil }
        switch period {
        case .week, .month, .quarter:
            return String(localized: "\(TCDateFormat.monthDay(busiest.start))에 가장 많이 남겼어요 · \(busiest.count)개", bundle: .l10n, locale: L10n.locale)
        case .year:
            let month = statistics.calendar.component(.month, from: busiest.start)
            return String(localized: "\(TCDateFormat.monthName(month))에 가장 많이 남겼어요 · \(busiest.count)개", bundle: .l10n, locale: L10n.locale)
        }
    }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                    Text(title)
                        .font(TCFont.title)
                        .foregroundStyle(TCColor.ink)
                    if let summaryLine {
                        Text(summaryLine)
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.inkSecondary)
                    }
                }

                Chart(statistics.buckets) { bucket in
                    BarMark(
                        x: .value(String(localized: "기간", bundle: .l10n, locale: L10n.locale), bucket.start, unit: unit),
                        y: .value(String(localized: "chart.cheers", defaultValue: "뿌듯", bundle: .l10n, locale: L10n.locale), bucket.count)
                    )
                    .foregroundStyle(bucket.start == busiestStart ? TCColor.chartBarHighlight : TCColor.chartBar)
                    .cornerRadius(period == .month || period == .quarter ? 1.5 : 4)
                    .accessibilityLabel(accessibilityName(for: bucket.start))
                    .accessibilityValue("\(bucket.count)개")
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
                .chartXAxis { xAxis }
                .frame(height: 170)
                .environment(\.locale, L10n.locale)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.trend")
    }

    @AxisContentBuilder
    private var xAxis: some AxisContent {
        switch period {
        case .week:
            AxisMarks(values: .stride(by: .day)) { value in
                // 요일 이름은 앱 언어로 직접 넣는다 (차트의 날짜 형식은 아이폰 언어를 따라 한국어로 남을 수 있어서)
                AxisValueLabel(centered: true) {
                    if let date = value.as(Date.self) {
                        Text(verbatim: TCDateFormat.shortWeekday(of: date))
                    }
                }
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
            }
        case .month:
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisValueLabel(format: .dateTime.day(), centered: true)
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
            }
        case .quarter:
            AxisMarks(values: .stride(by: .month)) { value in
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(TCDateFormat.shortMonthName(statistics.calendar.component(.month, from: date)))
                    }
                }
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
            }
        case .year:
            AxisMarks(values: .stride(by: .month)) { value in
                AxisValueLabel(centered: true) {
                    if let date = value.as(Date.self) {
                        Text("\(statistics.calendar.component(.month, from: date))")
                    }
                }
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
            }
        }
    }

    private func accessibilityName(for date: Date) -> String {
        switch period {
        case .week, .month, .quarter: return TCDateFormat.monthDay(date)
        case .year: return TCDateFormat.monthName(statistics.calendar.component(.month, from: date))
        }
    }
}

/// 그래프 세로축 눈금을 0, 1, 2 … 처럼 정수로만 만든다 (0.5 같은 눈금 방지).
enum ChartTicks {
    static func integers(upTo maxValue: Int) -> [Int] {
        let top = max(maxValue, 1)
        if top <= 4 { return Array(0...top) }
        let step = Int((Double(top) / 3).rounded(.up))
        return Array(stride(from: 0, through: top, by: step))
    }
}
