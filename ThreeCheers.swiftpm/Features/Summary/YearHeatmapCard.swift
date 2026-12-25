import SwiftUI

/// 한 해의 뿌듯 지도: 12줄(달) × 날짜 칸. 그날 남긴 개수가 많을수록 진한 라벤더.
struct YearHeatmapCard: View {
    let statistics: PraiseStatistics
    let calendar: Calendar
    var now: Date = .now

    /// 칸 크기에 대한 비율 (칸 = 1)
    private let gapRatio: CGFloat = 0.28
    private let rowGapRatio: CGFloat = 0.4
    private let labelRatio: CGFloat = 3.4
    private let columns = 31
    private let rows = 12

    private var months: [Date] {
        (0..<rows).compactMap { calendar.date(byAdding: .month, value: $0, to: statistics.interval.start) }
    }

    /// 너비 : 높이
    private var aspectRatio: CGFloat {
        let width = labelRatio + CGFloat(columns) + CGFloat(columns - 1) * gapRatio
        let height = CGFloat(rows) + CGFloat(rows - 1) * rowGapRatio
        return width / height
    }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                    Text("한 해의 뿌듯 지도")
                        .font(TCFont.title)
                        .foregroundStyle(TCColor.ink)
                    Text("칸이 진할수록 그날 뿌듯을 많이 남겼어요.")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }

                GeometryReader { proxy in
                    let cell = proxy.size.width / (labelRatio + CGFloat(columns) + CGFloat(columns - 1) * gapRatio)
                    VStack(alignment: .leading, spacing: cell * rowGapRatio) {
                        ForEach(months, id: \.self) { month in
                            monthRow(month, cell: cell)
                        }
                    }
                }
                .aspectRatio(aspectRatio, contentMode: .fit)

                legend
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.heatmap")
    }

    private func monthRow(_ month: Date, cell: CGFloat) -> some View {
        let monthNumber = calendar.component(.month, from: month)
        let dayCount = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let days = (0..<dayCount).compactMap { calendar.date(byAdding: .day, value: $0, to: month) }
        let counts = days.map { statistics.dayCounts[$0] ?? 0 }
        let recorded = counts.filter { $0 > 0 }.count

        return HStack(spacing: cell * gapRatio) {
            Text(TCDateFormat.shortMonthName(monthNumber))
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(width: cell * labelRatio - cell * gapRatio, alignment: .leading)
            ForEach(days.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: cell * 0.3, style: .continuous)
                    .fill(color(for: counts[index], on: days[index]))
                    .frame(width: cell, height: cell)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(TCDateFormat.monthName(monthNumber)), \(recorded)일 기록, 뿌듯 \(counts.reduce(0, +))개")
    }

    private func color(for count: Int, on day: Date) -> Color {
        if count == 0 && day > now { return TCColor.heatFuture }
        let level = min(count, TCColor.heatLevels.count - 1)
        return TCColor.heatLevels[level]
    }

    private var legend: some View {
        HStack(spacing: TCSpacing.xxs) {
            Spacer(minLength: 0)
            Text("적음")
            ForEach(TCColor.heatLevels.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(TCColor.heatLevels[index])
                    .frame(width: 10, height: 10)
            }
            Text("많음")
        }
        .font(TCFont.micro)
        .foregroundStyle(TCColor.inkSecondary)
        .accessibilityHidden(true)
    }
}
