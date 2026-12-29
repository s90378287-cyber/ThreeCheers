import SwiftUI

/// 홈의 "그때의 뿌듯" 카드: 예전에 남긴 실제 기록 하나를 다시 보여 준다.
/// 기록이 30개 이상일 때만 나오고, 어떤 기록을 보여 줄지는 `PraiseStore.pastPraise` 가 정한다.
struct PastPraiseCard: View {
    let entry: PraiseEntry
    let calendar: Calendar

    /// "어제", "23일 전", "1년 전"
    private var howLongAgo: String {
        let from = calendar.startOfDay(for: entry.createdAt)
        let to = calendar.startOfDay(for: .now)
        let parts = calendar.dateComponents([.year, .day], from: from, to: to)
        if let years = parts.year, years >= 1 { return String(localized: "\(years)년 전", bundle: .l10n, locale: L10n.locale) }
        let days = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        switch days {
        case ..<1: return String(localized: "오늘", bundle: .l10n, locale: L10n.locale)
        case 1: return String(localized: "어제", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "\(days)일 전", bundle: .l10n, locale: L10n.locale)
        }
    }

    var body: some View {
        TCCard(background: TCColor.secondarySoft) {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                HStack(spacing: TCSpacing.xs) {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(TCColor.secondaryStrong)
                        .accessibilityHidden(true)
                    Text("그때의 뿌듯")
                        .font(TCFont.title)
                        .foregroundStyle(TCColor.ink)
                    Spacer(minLength: 0)
                    Text(howLongAgo)
                        .font(TCFont.caption.weight(.semibold))
                        .foregroundStyle(TCColor.secondaryStrong)
                }

                Text(entry.displayContent)
                    .font(TCFont.body)
                    .foregroundStyle(TCColor.ink)
                    .lineLimit(5)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: TCSpacing.xs) {
                    if let category = entry.category {
                        CategoryChip(category: category)
                    }
                    Text(TCDateFormat.fullDate(entry.createdAt))
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }

                Text("예전의 내가 남긴 뿌듯이에요. 오늘의 나에게도 힘이 되길.")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.memory")
    }
}
