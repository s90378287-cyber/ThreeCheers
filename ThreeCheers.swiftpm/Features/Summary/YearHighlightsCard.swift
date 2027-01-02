import SwiftUI

/// 연간 결산 하이라이트: 한 해 동안 남긴 실제 기록에서 뽑은 이야기들.
/// 기록으로 계산할 수 없는 항목은 보여 주지 않는다.
struct YearHighlightsCard: View {
    let statistics: PraiseStatistics
    /// "올해", "작년", 또는 "2025년"
    let yearName: String

    private struct Highlight: Identifiable {
        let id: String
        let systemImage: String
        let title: String
        let value: String
    }

    private var highlights: [Highlight] {
        var items: [Highlight] = []
        let calendar = statistics.calendar

        if let busiest = statistics.busiestBucket {
            let month = calendar.component(.month, from: busiest.start)
            items.append(Highlight(id: "month", systemImage: "crown", title: String(localized: "가장 뿌듯했던 달", bundle: .l10n, locale: L10n.locale),
                                   value: String(localized: "\(TCDateFormat.monthName(month)) · \(busiest.count)개", bundle: .l10n, locale: L10n.locale)))
        }
        if statistics.longestStreak > 0 {
            items.append(Highlight(id: "streak", systemImage: "flame", title: String(localized: "가장 길게 이어 간 기록", bundle: .l10n, locale: L10n.locale),
                                   value: String(localized: "\(statistics.longestStreak)일 연속", bundle: .l10n, locale: L10n.locale)))
        }
        if let top = statistics.topCategory, let symbol = top.systemImage {
            // 기본 카테고리 또는 나만의 카테고리 (이름은 사용자가 쓴 그대로)
            items.append(Highlight(id: "category", systemImage: symbol, title: String(localized: "가장 많이 남긴 뿌듯", bundle: .l10n, locale: L10n.locale),
                                   value: String(localized: "\(top.label) · \(top.count)개", bundle: .l10n, locale: L10n.locale)))
        }
        if let weekday = statistics.topWeekdayIndex {
            items.append(Highlight(id: "weekday", systemImage: "calendar", title: String(localized: "자주 기록한 요일", bundle: .l10n, locale: L10n.locale),
                                   value: PraiseStatistics.weekdayNames[weekday]))
        }
        if let time = statistics.topTimeOfDay {
            items.append(Highlight(id: "time", systemImage: "clock", title: String(localized: "주로 기록한 시간", bundle: .l10n, locale: L10n.locale),
                                   value: "\(time.label) (\(time.hours))"))
        }
        return items
    }

    var body: some View {
        TCCard(background: TCColor.secondarySoft) {
            VStack(alignment: .leading, spacing: TCSpacing.md) {
                VStack(alignment: .leading, spacing: TCSpacing.xs) {
                    Text("\(yearName)의 뿌듯 결산")
                        .font(TCFont.title)
                        .foregroundStyle(TCColor.ink)
                    Text("\(statistics.recordedDays)일 동안 나를 \(statistics.total)번 칭찬했어요.")
                        .font(TCFont.body)
                        .foregroundStyle(TCColor.ink)
                }

                VStack(alignment: .leading, spacing: TCSpacing.sm) {
                    ForEach(highlights) { item in
                        HStack(spacing: TCSpacing.sm) {
                            Image(systemName: item.systemImage)
                                .font(TCFont.callout)
                                .foregroundStyle(TCColor.secondaryStrong)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(TCColor.surface))
                                .accessibilityHidden(true)
                            Text(item.title)
                                .font(TCFont.callout)
                                .foregroundStyle(TCColor.inkSecondary)
                            Spacer(minLength: TCSpacing.xs)
                            Text(item.value)
                                .font(TCFont.callout.weight(.semibold))
                                .foregroundStyle(TCColor.ink)
                                .multilineTextAlignment(.trailing)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }

                if let first = statistics.firstEntry {
                    VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                        Text("\(yearName) 첫 뿌듯 · \(TCDateFormat.monthDay(first.createdAt))")
                            .font(TCFont.caption.weight(.semibold))
                            .foregroundStyle(TCColor.secondaryStrong)
                        Text(first.displayContent)
                            .font(TCFont.callout)
                            .foregroundStyle(TCColor.ink)
                            .lineLimit(3)
                    }
                    .padding(TCSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                            .fill(TCColor.surface)
                    )
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.highlights")
    }
}
