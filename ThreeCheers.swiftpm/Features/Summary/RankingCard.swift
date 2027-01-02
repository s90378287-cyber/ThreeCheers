import SwiftUI

/// 결산의 '가장 많이 한 뿌듯 Top 3' 카드.
/// 기간 안에서 같은 뿌듯을 몇 번 남겼는지 순위로 보여 준다.
struct RankingCard: View {
    let items: [PraiseRanking.Item]
    /// "이번 달", "올해" 처럼 지금 보고 있는 기간
    let periodName: String

    private var subtitle: String {
        items.count < 3
            ? String(localized: "\(periodName) 기록을 모았어요. 뿌듯을 더 남기면 순위가 채워져요.", bundle: .l10n, locale: L10n.locale)
            : String(localized: "\(periodName) 가장 많이 남긴 뿌듯이에요.", bundle: .l10n, locale: L10n.locale)
    }

    var body: some View {
        TCCard(background: TCColor.accentSoft) {
            VStack(alignment: .leading, spacing: TCSpacing.md) {
                VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                    Text("가장 많이 한 뿌듯 Top 3")
                        .font(TCFont.title)
                        .foregroundStyle(TCColor.ink)
                    Text(subtitle)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: TCSpacing.xs) {
                    ForEach(items.indices, id: \.self) { index in
                        RankingRow(rank: index + 1, item: items[index])
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.ranking")
    }
}

/// 순위 한 줄: 1·2·3 배지 + 문구 + 개수
private struct RankingRow: View {
    let rank: Int
    let item: PraiseRanking.Item

    private var badgeFill: Color {
        switch rank {
        case 1: return TCColor.accent
        case 2: return TCColor.accentMid
        default: return TCColor.secondary
        }
    }

    var body: some View {
        HStack(spacing: TCSpacing.sm) {
            Text("\(rank)")
                .font(TCFont.callout.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Circle().fill(badgeFill))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(TCFont.callout.weight(.semibold))
                    .foregroundStyle(TCColor.ink)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(PraiseCategoryItem.resolve(category: item.category, customCategoryID: item.customCategoryID)?.title
                     ?? String(localized: "미분류", bundle: .l10n, locale: L10n.locale))
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }

            Spacer(minLength: TCSpacing.xs)

            Text("\(item.count)개")
                .font(TCFont.callout.weight(.bold))
                .foregroundStyle(TCColor.accent)
                .monospacedDigit()
        }
        .padding(.horizontal, TCSpacing.sm)
        .padding(.vertical, TCSpacing.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                .fill(TCColor.surface)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rank)위, \(item.title), \(item.count)개")
        .accessibilityIdentifier("summary.ranking.row")
    }
}

#Preview {
    RankingCard(
        items: PraiseRanking.top(3, from: PreviewSamples.rankingEntries),
        periodName: String(localized: "이번 달", bundle: .l10n, locale: L10n.locale)
    )
    .padding()
    .tcScreenBackground()
}

/// 미리보기에서만 쓰는 예시 기록 (앱 실행 경로에서는 쓰지 않음)
private enum PreviewSamples {
    static let rankingEntries = [
        PraiseEntry(content: "물 한 잔 마심", category: .selfCare),
        PraiseEntry(content: "물 한 잔 마심", category: .selfCare),
        PraiseEntry(content: "제때 쉼", category: .rest),
        PraiseEntry(content: "운동·산책함", category: .effort),
    ]
}
