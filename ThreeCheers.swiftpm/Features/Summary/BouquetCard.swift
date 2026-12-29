import SwiftUI

/// 결산 분기·연간 맨 위의 「나에게 주는 꽃다발」.
///
/// 그 기간에 기록이 있던 달의 꽃을 모아 꽃다발로 묶는다. 많이 남길수록 송이가 늘고,
/// 하루 1개 남긴 날은 봉오리 · 2개는 반쯤 핀 꽃 · 3개 이상은 활짝 핀 큰 꽃.
/// 기록이 없는 날·달은 초록 풀이 채운다. 기록이 하나도 없으면 빈 상태 문구를 보여 준다.
struct BouquetCard: View {
    let bouquet: PraiseBouquet
    let title: String
    let onGift: () -> Void
    /// 연간이면 「올해의 뿌듯 카드 만들기」 (기록이 없어도 빈 카드를 만들 수 있다)
    var onYearCard: (() -> Void)? = nil

    private var recordedBunches: [PraiseBouquet.Bunch] { bouquet.bunches.filter { $0.count > 0 } }

    /// 화면 읽기용 꽃다발 설명
    private var artDescription: String {
        let flowers = recordedBunches.map { String(localized: "\(TCDateFormat.monthName($0.month)) \($0.flower.label) \($0.blooms)송이", bundle: .l10n, locale: L10n.locale) }
        let leaves = bouquet.bunches.count - recordedBunches.count
        let flowerList = flowers.joined(separator: ", ")
        let stages = PraiseBouquetText.stages(bouquet)
        var text = String(localized: "꽃다발 그림. \(flowerList). \(stages)", bundle: .l10n, locale: L10n.locale)
        if leaves > 0 { text += ". " + String(localized: "기록이 없던 \(leaves)달은 초록 풀잎으로 채웠어요", bundle: .l10n, locale: L10n.locale) }
        return text
    }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                header

                if bouquet.isEmpty {
                    emptyState
                } else {
                    TCBouquetView(bouquet: bouquet)
                        .frame(maxWidth: 300)
                        .frame(maxWidth: .infinity)
                        .padding(TCSpacing.xs)
                        .background(
                            RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                                .fill(TCFlowerPalette.garden().paper)
                        )
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(artDescription)
                        .accessibilityIdentifier("summary.bouquet.art")

                    legend

                    Text("모두 \(bouquet.total)개의 뿌듯이 \(bouquet.bloomCount)송이 꽃이 되었어요. \(PraiseBouquetText.stages(bouquet))")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.ink)
                        .accessibilityIdentifier("summary.bouquet.footer")

                    Button(action: onGift) {
                        Label("나에게 꽃다발 선물하기", systemImage: "gift.fill")
                    }
                    .buttonStyle(TCPrimaryButtonStyle())
                    .accessibilityHint("꽃다발 카드를 만들어 사진에 저장하거나 공유해요")
                    .accessibilityIdentifier("summary.bouquet.gift")
                }

                if let onYearCard {
                    Button(action: onYearCard) {
                        Label("올해의 뿌듯 카드 만들기", systemImage: "rectangle.portrait.on.rectangle.portrait")
                            .font(TCFont.headline)
                            .foregroundStyle(TCColor.accent)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(
                                RoundedRectangle(cornerRadius: TCRadius.button, style: .continuous)
                                    .fill(TCColor.accentSoft)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: TCRadius.button, style: .continuous)
                                    .stroke(TCColor.accentBorder, lineWidth: 1.5)
                            )
                    }
                    .buttonStyle(TCPressableStyle())
                    .accessibilityHint("올해의 기록을 세로 카드(1080×1920)로 만들어 저장하거나 공유해요")
                    .accessibilityIdentifier("summary.shareCard.make")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.bouquet")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xxs) {
            HStack(spacing: TCSpacing.xs) {
                Image(systemName: "gift.fill")
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.accent)
                    .accessibilityHidden(true)
                Text(title)
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("summary.bouquet.title")
            }
            Text("내가 키운 꽃을 모아 나에게 선물해요")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
        }
    }

    private var emptyState: some View {
        VStack(spacing: TCSpacing.sm) {
            GardenPlotView(flower: bouquet.bunches.first?.flower ?? .cherry, count: 0, seed: 0)
                .frame(width: 56, height: 64)
            Text("아직 꽃다발을 만들 만큼 꽃이 자라지 않았어요. 한 송이부터 심어 볼까요?")
                .font(TCFont.callout)
                .foregroundStyle(TCColor.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, TCSpacing.md)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("summary.bouquet.empty")
    }

    /// 달별 꽃 안내 (3칸씩 줄)
    private var legend: some View {
        let rows = stride(from: 0, to: bouquet.bunches.count, by: 3).map {
            Array(bouquet.bunches[$0..<min($0 + 3, bouquet.bunches.count)])
        }
        return VStack(alignment: .leading, spacing: TCSpacing.xxs) {
            ForEach(rows.indices, id: \.self) { index in
                HStack(spacing: TCSpacing.xs) {
                    ForEach(rows[index]) { bunch in
                        BouquetLegendItem(bunch: bunch)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(0..<(3 - rows[index].count), id: \.self) { _ in
                        Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
                    }
                }
            }
        }
    }
}

/// "10월 장미 12" — 기록이 없는 달은 잎 그림
private struct BouquetLegendItem: View {
    let bunch: PraiseBouquet.Bunch

    var body: some View {
        HStack(spacing: TCSpacing.xxs) {
            Group {
                if bunch.count > 0 {
                    FlowerHeadView(flower: bunch.flower)
                } else {
                    GardenPlotView(flower: bunch.flower, count: 0, seed: 0)
                }
            }
            .frame(width: 22, height: 22)
            VStack(alignment: .leading, spacing: 0) {
                Text(bunch.isFuture ? String(localized: "\(TCDateFormat.shortMonthName(bunch.month)) · 꽃씨 전", bundle: .l10n, locale: L10n.locale) : String(localized: "\(TCDateFormat.shortMonthName(bunch.month)) \(bunch.flower.label)", bundle: .l10n, locale: L10n.locale))
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(bunch.count > 0 ? String(localized: "\(bunch.count)개", bundle: .l10n, locale: L10n.locale) : (bunch.isFuture ? String(localized: "다가올 달", bundle: .l10n, locale: L10n.locale) : String(localized: "풀잎", bundle: .l10n, locale: L10n.locale)))
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(legendLabel)
        .accessibilityIdentifier("summary.bouquet.month")
    }

    private var legendLabel: String {
        if bunch.count > 0 {
            return String(localized: "\(TCDateFormat.monthName(bunch.month)) \(bunch.flower.label), 뿌듯 \(bunch.count)개, 꽃 \(bunch.blooms)송이", bundle: .l10n, locale: L10n.locale)
        }
        if bunch.isFuture { return String(localized: "\(TCDateFormat.monthName(bunch.month)), 아직 꽃씨를 받기 전이에요. 초록 풀잎으로 채웠어요", bundle: .l10n, locale: L10n.locale) }
        return String(localized: "\(TCDateFormat.monthName(bunch.month)) \(bunch.flower.label), 기록이 없어 초록 풀잎으로 채웠어요", bundle: .l10n, locale: L10n.locale)
    }
}

/// 사진 저장·공유용 꽃다발 카드 (360 × 450pt → 3배로 1080 × 1350 px)
struct BouquetShareCard: View {
    let bouquet: PraiseBouquet
    let title: String

    static let size = CGSize(width: 360, height: 450)

    var body: some View {
        let garden = TCFlowerPalette.garden()
        let months = bouquet.bunches.filter { $0.count > 0 }
            .map { String(localized: "\(TCDateFormat.monthName($0.month)) \($0.flower.label)", bundle: .l10n, locale: L10n.locale) }
            .joined(separator: " · ")
        VStack(spacing: TCSpacing.xs) {
            Text("뿌듯")
                .font(TCFont.eyebrow)
                .tracking(TCFont.eyebrowTracking)
                .foregroundStyle(TCColor.accent)
            Text(title)
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)
                .multilineTextAlignment(.center)
            Text("내가 키운 꽃을 모아 나에게 선물해요")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)

            TCBouquetView(bouquet: bouquet)
                .frame(height: 276)

            Text("\(bouquet.total)개의 뿌듯 · \(bouquet.bloomCount)송이")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.accent)
            Text(PraiseBouquetText.stages(bouquet))
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)

            if !months.isEmpty {
                Text(months)
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, TCSpacing.lg)
        .padding(.vertical, TCSpacing.md)
        .frame(width: Self.size.width, height: Self.size.height)
        .background(
            LinearGradient(colors: [TCColor.accentSoft, garden.paper, garden.paper],
                           startPoint: .top, endPoint: .bottom)
        )
    }
}

/// 꽃다발 단계 설명: "큰 꽃 4 · 중간 꽃 3 · 봉오리 5"
enum PraiseBouquetText {
    static func stages(_ bouquet: PraiseBouquet) -> String {
        var parts: [String] = []
        if bouquet.fullCount > 0 { parts.append(String(localized: "큰 꽃 \(bouquet.fullCount)", bundle: .l10n, locale: L10n.locale)) }
        if bouquet.halfCount > 0 { parts.append(String(localized: "중간 꽃 \(bouquet.halfCount)", bundle: .l10n, locale: L10n.locale)) }
        if bouquet.budCount > 0 { parts.append(String(localized: "봉오리 \(bouquet.budCount)", bundle: .l10n, locale: L10n.locale)) }
        return parts.joined(separator: " · ")
    }
}
