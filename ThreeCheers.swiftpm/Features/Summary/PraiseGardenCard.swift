import SwiftUI

/// 결산 맨 위의 「한 달 뿌듯 정원」.
///
/// 그 달의 날짜를 달력처럼 7칸씩 늘어놓고, 뿌듯을 남긴 날에는 그 달의 꽃이 핀다.
/// 기록이 없는 날은 흙·새싹·잔디로 채워 정원이 휑하지 않게 한다. 꽃은 그림 파일 없이 수채화 느낌의
/// 벡터 그림(`TCFlowerPainter`)으로 그리고, 색은 `TCFlowerPalette` 만 쓴다 (테마를 바꾸면 정원 색도 바뀐다).
/// 보여 주는 개수는 모두 저장된 실제 기록에서 센 값이다.
struct PraiseGardenCard: View {
    let month: Date
    let flower: GardenFlower
    let spots: [PraiseGardenSpot]
    let calendar: Calendar
    var now: Date = .now

    private var rows: [[PraiseGardenSpot]] {
        stride(from: 0, to: spots.count, by: 7).map { Array(spots[$0..<min($0 + 7, spots.count)]) }
    }

    private var totalFlowers: Int { spots.reduce(0) { $0 + $1.entryCount } }
    private var bloomedDays: Int { spots.filter { $0.bloom.hasFlower }.count }
    private var monthNumber: Int { calendar.component(.month, from: month) }
    private var isCurrentMonth: Bool { calendar.isDate(month, equalTo: now, toGranularity: .month) }

    private var footer: String {
        if totalFlowers == 0 {
            return isCurrentMonth
                ? String(localized: "아직 핀 꽃이 없어요. 오늘 뿌듯을 남기면 첫 꽃이 펴요.", bundle: .l10n, locale: L10n.locale)
                : String(localized: "\(TCDateFormat.monthName(monthNumber))에는 핀 꽃이 없어요. 잔디가 다음 꽃을 기다리고 있어요.", bundle: .l10n, locale: L10n.locale)
        }
        let prefix = isCurrentMonth ? String(localized: "이번 달", bundle: .l10n, locale: L10n.locale) : String(localized: "\(TCDateFormat.monthName(monthNumber))에는", bundle: .l10n, locale: L10n.locale)
        return String(localized: "\(prefix) \(totalFlowers)개의 뿌듯으로 정원이 채워졌어요. \(bloomedDays)일 동안 꽃이 폈어요.", bundle: .l10n, locale: L10n.locale)
    }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                header
                weekdayHeader
                garden
                Text(footer)
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("summary.garden.footer")
                legend
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("summary.garden")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xxs) {
            HStack(spacing: TCSpacing.xs) {
                Image(systemName: "leaf.fill")
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.accent)
                    .accessibilityHidden(true)
                Text(PraiseGarden.title(for: month, flower: flower, calendar: calendar))
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                    .accessibilityIdentifier("summary.garden.title")
            }
            Text("매달 다른 꽃으로 채워져요. 뿌듯을 남긴 날에 꽃이 피어요.")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
        }
    }

    private var weekdayHeader: some View {
        HStack(spacing: 0) {
            ForEach(Array(MonthGrid.weekdaySymbols(calendar: calendar).enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    /// LazyVGrid 대신 VStack + HStack 줄: 카드 높이가 흔들리지 않고 UI 테스트가 모든 칸을 찾을 수 있다.
    private var garden: some View {
        VStack(spacing: TCSpacing.xxs) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 0) {
                    ForEach(rows[rowIndex]) { spot in
                        GardenSpotView(spot: spot, flower: flower, isFuture: isFuture(spot))
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.vertical, TCSpacing.xs)
        .padding(.horizontal, TCSpacing.xxs)
        .background(
            RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                .fill(TCFlowerPalette.garden().ground)
        )
    }

    /// 꽃 단계 안내 한 줄: 0 흙 · 1 봉오리 · 2 반쯤 · 3 활짝 (홈의 '오늘의 뿌듯 3칸'과 같은 리듬. 3개 이상은 모두 활짝)
    private var legend: some View {
        HStack(spacing: TCSpacing.xxs) {
            ForEach(DailyCheerGoal.stageLegend, id: \.count) { stage in
                HStack(spacing: 1) {
                    GardenPlotView(flower: flower, count: stage.count, seed: 0)
                        .frame(width: 26, height: 30)
                    Text("\(stage.count) \(stage.label)")
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                if stage.count < DailyCheerGoal.target {
                    Text("·")
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkDisabled)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("꽃 단계: \(DailyCheerGoal.stageLegendLine)")
        .accessibilityIdentifier("summary.garden.legend")
    }

    private func isFuture(_ spot: PraiseGardenSpot) -> Bool {
        guard let day = spot.day else { return false }
        return day > calendar.startOfDay(for: now)
    }
}

/// 정원 한 칸: 식물(40pt) + 날짜 숫자(11pt)
private struct GardenSpotView: View {
    let spot: PraiseGardenSpot
    let flower: GardenFlower
    let isFuture: Bool

    var body: some View {
        if spot.isBlank {
            Color.clear.frame(height: 51)
                .accessibilityHidden(true)
        } else {
            VStack(spacing: 0) {
                GardenPlotView(flower: flower, count: spot.entryCount, isFuture: isFuture, seed: spot.dayNumber)
                    .frame(height: 40)

                Text("\(spot.dayNumber)")
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
                    .frame(height: 11)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                spot.bloom.hasFlower
                    ? String(localized: "\(spot.dayNumber)일, 꽃 \(spot.entryCount)송이", bundle: .l10n, locale: L10n.locale)
                    : String(localized: "\(spot.dayNumber)일, 아직 꽃이 없어요", bundle: .l10n, locale: L10n.locale)
            )
            .accessibilityIdentifier("garden.spot")
        }
    }
}
