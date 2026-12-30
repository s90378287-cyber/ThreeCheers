import SwiftUI

/// 올해의 뿌듯 카드 (360 × 640pt → 3배로 1080 × 1920 px, 세로 스토리 크기).
/// 테마 파스텔 그라데이션 바탕, 앱 이름·연도, 모은 개수·기록한 날·가장 긴 연속, Top 3, 응원 한 줄,
/// 올해의 꽃다발(또는 기록이 없으면 새싹 정원)로 꾸민다. 모든 숫자는 실제 기록에서 센 값이다.
struct YearPraiseCardView: View {
    let card: YearPraiseCard
    let bouquet: PraiseBouquet

    static let size = CGSize(width: 360, height: 640)

    var body: some View {
        let garden = TCFlowerPalette.garden()
        VStack(spacing: TCSpacing.sm) {
            VStack(spacing: TCSpacing.xxs) {
                Text("뿌듯")
                    .font(TCFont.display)
                    .foregroundStyle(TCColor.accent)
                Text("\(String(card.year))년 올해의 뿌듯 카드")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
            }
            .padding(.top, TCSpacing.sm)

            if card.isEmpty {
                emptyGarden
            } else {
                TCBouquetView(bouquet: bouquet)
                    .frame(height: 220)
            }

            HStack(spacing: TCSpacing.xs) {
                stat(value: "\(card.total)", unit: String(localized: "unit.count", defaultValue: "개", bundle: .l10n, locale: L10n.locale), title: String(localized: "모은 뿌듯", bundle: .l10n, locale: L10n.locale))
                stat(value: "\(card.recordedDays)", unit: String(localized: "unit.days", defaultValue: "일", bundle: .l10n, locale: L10n.locale), title: String(localized: "기록한 날", bundle: .l10n, locale: L10n.locale))
                stat(value: "\(card.longestStreak)", unit: String(localized: "unit.days", defaultValue: "일", bundle: .l10n, locale: L10n.locale), title: String(localized: "가장 긴 연속", bundle: .l10n, locale: L10n.locale))
            }

            if !card.top.isEmpty {
                VStack(alignment: .leading, spacing: TCSpacing.xs) {
                    Text("가장 많이 한 뿌듯")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                    ForEach(Array(card.top.enumerated()), id: \.element.id) { index, item in
                        HStack(spacing: TCSpacing.xs) {
                            Text("\(index + 1)")
                                .font(TCFont.numberSmall)
                                .foregroundStyle(TCColor.accent)
                                .frame(width: 18)
                            Text(item.title)
                                .font(TCFont.callout)
                                .foregroundStyle(TCColor.ink)
                                .lineLimit(1)
                            Spacer(minLength: TCSpacing.xs)
                            Text("\(item.count)번")
                                .font(TCFont.caption)
                                .foregroundStyle(TCColor.inkSecondary)
                        }
                    }
                }
                .padding(TCSpacing.sm)
                .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(garden.paper.opacity(0.85)))
            }

            Spacer(minLength: 0)

            Text(card.cheer)
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            decoration
                .padding(.bottom, TCSpacing.sm)
        }
        .padding(.horizontal, TCSpacing.lg)
        .padding(.vertical, TCSpacing.md)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(
            LinearGradient(colors: [TCColor.accentSoft, garden.paper, TCColor.secondarySoft],
                           startPoint: .top, endPoint: .bottom)
        )
    }

    private func stat(value: String, unit: String, title: String) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(value)
                    .font(TCFont.number)
                    .foregroundStyle(TCColor.ink)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(unit)
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }
            Text(title)
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, TCSpacing.xs)
        .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(TCColor.surface.opacity(0.8)))
    }

    /// 기록이 없을 때: 꽃 대신 새싹·잔디 정원
    private var emptyGarden: some View {
        VStack(spacing: TCSpacing.xs) {
            HStack(spacing: 0) {
                ForEach(0..<5, id: \.self) { index in
                    GardenPlotView(flower: bouquet.bunches.first?.flower ?? .cherry, count: 0, seed: index)
                        .frame(width: 52, height: 60)
                }
            }
            Text("아직 꽃이 피지 않았어요")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
        }
        .frame(height: 220)
    }

    /// 아래 꽃 장식: 그해 달마다의 꽃 (기록이 있던 달은 활짝, 없던 달은 봉오리처럼 작게)
    private var decoration: some View {
        HStack(spacing: 2) {
            ForEach(bouquet.bunches) { bunch in
                Group {
                    if bunch.isFuture {
                        // 아직 꽃씨를 받기 전인 달은 새싹
                        GardenPlotView(flower: bunch.flower, count: 0, seed: bunch.month)
                    } else {
                        FlowerHeadView(flower: bunch.flower, openness: bunch.count > 0 ? 1 : 0.4)
                            .opacity(bunch.count > 0 ? 1 : 0.45)
                    }
                }
                .frame(width: 22, height: 22)
            }
        }
    }
}
