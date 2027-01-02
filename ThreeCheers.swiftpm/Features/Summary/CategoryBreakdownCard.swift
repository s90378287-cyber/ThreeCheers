import Charts
import SwiftUI

/// 카테고리별 분포: 도넛 그래프 + 카테고리별 막대 목록 (기본 6종 + 나만의 카테고리 + 미분류)
struct CategoryBreakdownCard: View {
    let statistics: PraiseStatistics

    private var rows: [PraiseStatistics.CategoryCount] { statistics.categories }

    var body: some View {
        let maxCount = rows.map(\.count).max() ?? 1
        let total = max(statistics.total, 1)

        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.md) {
                Text("카테고리별")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)

                Chart(rows) { row in
                    SectorMark(
                        angle: .value(String(localized: "개수", bundle: .l10n, locale: L10n.locale), row.count),
                        innerRadius: .ratio(0.62),
                        angularInset: 1.5
                    )
                    .cornerRadius(4)
                    .foregroundStyle(row.color)
                }
                .chartLegend(.hidden)
                .frame(width: 150, height: 150)
                .overlay {
                    VStack(spacing: 0) {
                        Text("\(statistics.total)")
                            .font(TCFont.numberSmall)
                            .foregroundStyle(TCColor.ink)
                        Text("개")
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.inkSecondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true) // 아래 목록이 같은 내용을 읽어 준다

                VStack(spacing: TCSpacing.sm) {
                    ForEach(rows) { row in
                        let percent = Int((Double(row.count) / Double(total) * 100).rounded())
                        HStack(spacing: TCSpacing.sm) {
                            Circle()
                                .fill(row.color)
                                .frame(width: 10, height: 10)
                            Text(row.label)
                                .font(TCFont.callout)
                                .foregroundStyle(TCColor.ink)
                                // 나만의 카테고리 이름(최대 8자)이 길면 줄여서 한 줄에
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .frame(width: 72, alignment: .leading)
                            GeometryReader { proxy in
                                Capsule()
                                    .fill(row.color)
                                    .frame(width: max(8, proxy.size.width * CGFloat(row.count) / CGFloat(maxCount)))
                            }
                            .frame(height: 10)
                            Text("\(row.count)")
                                .font(TCFont.callout.weight(.semibold))
                                .foregroundStyle(TCColor.ink)
                                .monospacedDigit()
                                .frame(minWidth: 24, alignment: .trailing)
                            Text("\(percent)%")
                                .font(TCFont.caption)
                                .foregroundStyle(TCColor.inkSecondary)
                                .monospacedDigit()
                                .frame(minWidth: 36, alignment: .trailing)
                        }
                        // UI 테스트가 "쉼 1개" 처럼 이 이름으로 시작하는지 확인한다. 형식을 바꾸지 않는다.
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(row.label) \(row.count)개, \(percent)퍼센트")
                        .accessibilityIdentifier("summary.category")
                    }
                }
            }
        }
    }
}
