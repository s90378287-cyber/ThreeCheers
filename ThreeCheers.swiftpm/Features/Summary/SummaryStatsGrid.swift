import SwiftUI

/// 숫자 네 개를 2×2 로 보여 주는 요약: 뿌듯 수 · 기록한 날 · 최장 연속 · 하루 평균
struct SummaryStatsGrid: View {
    let statistics: PraiseStatistics

    var body: some View {
        let columns = [GridItem(.flexible(), spacing: TCSpacing.sm), GridItem(.flexible(), spacing: TCSpacing.sm)]
        let average = statistics.averagePerRecordedDay.formatted(.number.precision(.fractionLength(0...1)))

        LazyVGrid(columns: columns, spacing: TCSpacing.sm) {
            StatTile(title: String(localized: "뿌듯 수", bundle: .l10n, locale: L10n.locale), value: "\(statistics.total)", unit: String(localized: "unit.count", defaultValue: "개", bundle: .l10n, locale: L10n.locale),
                     caption: nil, tone: TCColor.accentSoft)
            StatTile(title: String(localized: "기록한 날", bundle: .l10n, locale: L10n.locale), value: "\(statistics.recordedDays)", unit: String(localized: "unit.days", defaultValue: "일", bundle: .l10n, locale: L10n.locale),
                     caption: statistics.elapsedDays > 0 ? String(localized: "\(statistics.elapsedDays)일 중", bundle: .l10n, locale: L10n.locale) : nil,
                     tone: TCColor.secondarySoft)
            StatTile(title: String(localized: "최장 연속", bundle: .l10n, locale: L10n.locale), value: "\(statistics.longestStreak)", unit: String(localized: "unit.days", defaultValue: "일", bundle: .l10n, locale: L10n.locale),
                     caption: String(localized: "하루도 빠짐없이", bundle: .l10n, locale: L10n.locale), tone: TCColor.secondarySoft)
            StatTile(title: String(localized: "하루 평균", bundle: .l10n, locale: L10n.locale), value: average, unit: String(localized: "unit.count", defaultValue: "개", bundle: .l10n, locale: L10n.locale),
                     caption: String(localized: "기록한 날 기준", bundle: .l10n, locale: L10n.locale), tone: TCColor.accentSoft)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.stats")
    }
}

/// 숫자 하나를 크게 보여 주는 타일
struct StatTile: View {
    let title: String
    let value: String
    let unit: String
    let caption: String?
    let tone: Color

    var body: some View {
        TCCard(background: tone) {
            VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                Text(title)
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.inkSecondary)
                HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xxs) {
                    Text(value)
                        .font(TCFont.number)
                        .foregroundStyle(TCColor.ink)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text(unit)
                        .font(TCFont.headline)
                        .foregroundStyle(TCColor.inkSecondary)
                }
                Text(caption ?? " ")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .accessibilityHidden(caption == nil)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
