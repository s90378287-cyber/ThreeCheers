import SwiftUI

// 홈 화면 · 잠금 화면 위젯 「뿌듯」의 화면.
// 위젯 확장(ThreeCheersWidget/PpudutWidget)과 앱 설정의 위젯 미리보기가 같은 화면을 쓴다.
// 위젯마다 '위젯 편집'에서 테마를 따로 고를 수 있어서, 색은 전역 테마 대신 넘겨받은 테마의 팔레트(TCThemePalette)를 쓴다.
// 꽃은 TCFlowerPainter 그림. 숫자와 문장은 모두 WidgetSnapshot(실제 기록) 값이다.

// MARK: - 오늘의 뿌듯

/// 작은 위젯 '오늘의 뿌듯': 오늘 N/3 (홈의 3칸과 같은 표시) + 오늘의 꽃 + 날짜 + 짧은 응원
struct PpudutTodaySmallView: View {
    let snapshot: WidgetSnapshot
    let theme: AppTheme
    var now: Date = .now

    var body: some View {
        let palette = theme.palette
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .top) {
                Text("오늘의 뿌듯")
                    .font(TCFont.caption)
                    .foregroundStyle(palette.accent)
                Spacer(minLength: 0)
                GardenPlotView(flower: snapshot.flower(), count: snapshot.todayCount, seed: 3, theme: theme)
                    .frame(width: 40, height: 40)
            }
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(DailyCheerGoal.filled(snapshot.todayCount))")
                    .font(TCFont.number)
                    .foregroundStyle(TCColor.ink)
                Text("/\(DailyCheerGoal.target)")
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.inkSecondary)
                if let extra = DailyCheerGoal.extraText(snapshot.todayCount) {
                    Text(extra)
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            Text(TCDateFormat.dayWithWeekday(now))
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
            Spacer(minLength: 0)
            Text(WidgetSnapshot.cheer(todayCount: snapshot.todayCount))
                .font(TCFont.caption)
                .foregroundStyle(TCColor.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("오늘의 뿌듯 \(snapshot.todayCount)개, \(DailyCheerGoal.counterAccessibilityValue(snapshot.todayCount)). \(snapshot.flower().label). \(WidgetSnapshot.cheer(todayCount: snapshot.todayCount))")
    }
}

/// 중간 위젯 '오늘의 기록 3줄': 오늘 남긴 문장 최대 3개 + 오른쪽 위 [+ 쓰기]
struct PpudutTodayLinesView: View {
    let snapshot: WidgetSnapshot
    let theme: AppTheme

    var body: some View {
        let palette = theme.palette
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack(alignment: .center, spacing: TCSpacing.xs) {
                GardenPlotView(flower: snapshot.flower(), count: snapshot.todayCount, seed: 5, theme: theme)
                    .frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 0) {
                    Text("오늘의 뿌듯")
                        .font(TCFont.micro)
                        .foregroundStyle(palette.accent)
                    HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xxs) {
                        Text(DailyCheerGoal.counterText(snapshot.todayCount))
                            .font(TCFont.headline)
                            .foregroundStyle(TCColor.ink)
                        if let extra = DailyCheerGoal.extraText(snapshot.todayCount) {
                            Text(extra)
                                .font(TCFont.micro)
                                .foregroundStyle(TCColor.inkSecondary)
                        }
                    }
                }
                Spacer(minLength: 0)
                PpudutWriteButton(theme: theme)
            }

            if snapshot.todayLines.isEmpty {
                Spacer(minLength: 0)
                Text("아직 오늘의 뿌듯이 없어요.\n+ 쓰기로 첫 줄을 남겨 볼까요?")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .lineLimit(2)
                Spacer(minLength: 0)
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(Array(snapshot.todayLines.prefix(WidgetSnapshot.todayTextLimit).enumerated()), id: \.offset) { _, text in
                        HStack(spacing: 6) {
                            Circle()
                                .fill(palette.accentMid)
                                .frame(width: 5, height: 5)
                            Text(text)
                                .font(TCFont.caption)
                                .foregroundStyle(TCColor.ink)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(linesLabel)
    }

    private var linesLabel: String {
        if snapshot.todayLines.isEmpty { return String(localized: "오늘의 뿌듯 0개. 아직 오늘의 뿌듯이 없어요.", bundle: .l10n, locale: L10n.locale) }
        let lines = snapshot.todayLines.prefix(WidgetSnapshot.todayTextLimit).joined(separator: ", ")
        return String(localized: "오늘의 뿌듯 \(snapshot.todayCount)개. \(lines)", bundle: .l10n, locale: L10n.locale)
    }
}

/// [+ 쓰기] : 누르면 홈에서 글 작성 시트 (ppudut://write)
struct PpudutWriteButton: View {
    let theme: AppTheme

    var body: some View {
        Link(destination: PpudutDeepLink.write) {
            Label("쓰기", systemImage: "plus")
                .font(TCFont.caption.weight(.semibold))
                .foregroundStyle(theme.palette.accent)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(theme.palette.surface.opacity(0.85)))
                .overlay(Capsule().stroke(theme.palette.accentBorder, lineWidth: 1))
        }
        .accessibilityLabel("뿌듯 쓰기")
    }
}

// MARK: - 빠른 뿌듯

/// 빠른 뿌듯 칩 하나의 모양 (위젯에서는 Button(intent:)로 감싼다)
struct PpudutChipLabel: View {
    let chip: QuickPraiseChip
    let theme: AppTheme

    var body: some View {
        // 칩에 색을 따로 골랐으면 그 색, 아니면 위젯 테마 색
        let tint = (chip.tintTheme ?? theme).palette
        VStack(spacing: 3) {
            Image(systemName: chip.systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint.accent)
            Text(chip.title)
                .font(TCFont.micro)
                .foregroundStyle(TCColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(theme.palette.surface.opacity(0.9)))
        .overlay(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).stroke(tint.accentBorder, lineWidth: 1))
        .accessibilityLabel("\(chip.title) 바로 남기기")
    }
}

/// 중간 위젯 '빠른 뿌듯': 위에 오늘 개수 + [+ 쓰기], 아래에 빠른 칩 3개
struct PpudutQuickWidgetView<ChipButton: View>: View {
    let snapshot: WidgetSnapshot
    let theme: AppTheme
    let chips: [QuickPraiseChip]
    /// 위젯: Button(intent: QuickPraiseIntent) · 앱 미리보기: 모양만
    @ViewBuilder let chipButton: (QuickPraiseChip) -> ChipButton

    var body: some View {
        let palette = theme.palette
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack(alignment: .center, spacing: TCSpacing.xs) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("빠른 뿌듯")
                        .font(TCFont.micro)
                        .foregroundStyle(palette.accent)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("오늘")
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.inkSecondary)
                        Text("\(DailyCheerGoal.filled(snapshot.todayCount))")
                            .font(TCFont.numberSmall)
                            .foregroundStyle(TCColor.ink)
                        Text("/\(DailyCheerGoal.target)")
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.inkSecondary)
                        // 앞에 이미 '오늘'이 있어 개수만 덧붙인다
                        if DailyCheerGoal.extraText(snapshot.todayCount) != nil {
                            Text("· \(snapshot.todayCount)개")
                                .font(TCFont.micro)
                                .foregroundStyle(TCColor.inkSecondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                PpudutWriteButton(theme: theme)
            }
            HStack(spacing: TCSpacing.xs) {
                ForEach(chips) { chip in
                    chipButton(chip)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - 이달의 정원

/// 작은 위젯 '이달의 꽃': 이번 달 대표 꽃 한 송이 크게 + 이번 달 N일 기록
struct PpudutGardenSmallView: View {
    let snapshot: WidgetSnapshot
    let theme: AppTheme

    var body: some View {
        let flower = snapshot.flower()
        let palette = theme.palette
        VStack(alignment: .leading, spacing: 2) {
            Text("\(TCDateFormat.monthName(snapshot.month()))의 꽃 · \(flower.label)")
                .font(TCFont.caption)
                .foregroundStyle(palette.accent)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Group {
                if snapshot.recordedDays > 0 {
                    // 기록한 날이 많을수록 활짝 (1일 반쯤 · 5일 이상 활짝)
                    FlowerHeadView(flower: flower, openness: min(1, 0.45 + 0.11 * CGFloat(snapshot.recordedDays)), theme: theme)
                } else {
                    GardenPlotView(flower: flower, count: 0, seed: 1, theme: theme)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Text("이번 달 \(snapshot.recordedDays)일 기록")
                .font(TCFont.caption.weight(.semibold))
                .foregroundStyle(TCColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(TCDateFormat.monthName(snapshot.month()))의 꽃 \(flower.label). 이번 달 \(snapshot.recordedDays)일 기록")
    }
}

/// 중간 위젯 '이달의 정원': 이번 달 미니 정원 + 꽃 이름 + 기록 수
struct PpudutGardenMediumView: View {
    let snapshot: WidgetSnapshot
    let theme: AppTheme

    var body: some View {
        let flower = snapshot.flower()
        HStack(spacing: TCSpacing.sm) {
            VStack(alignment: .leading, spacing: TCSpacing.xxs) {
                Text("\(TCDateFormat.monthName(snapshot.month()))의 정원")
                    .font(TCFont.caption)
                    .foregroundStyle(theme.palette.accent)
                Text(flower.label)
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Text("이번 달 \(snapshot.recordedDays)일 기록")
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Text("뿌듯 \(snapshot.monthTotal)개 · 오늘 \(snapshot.todayCount)개")
                    .font(TCFont.micro)
                    .foregroundStyle(TCColor.inkSecondary)
            }
            .frame(maxWidth: 112, maxHeight: .infinity, alignment: .topLeading)

            PpudutMiniGarden(snapshot: snapshot, flower: flower, theme: theme)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(TCDateFormat.monthName(snapshot.month()))의 정원, \(flower.label). 이번 달 \(snapshot.recordedDays)일 기록, 뿌듯 \(snapshot.monthTotal)개")
    }
}

/// 위젯용 작은 달 정원: 기록한 날은 꽃(개수만큼 크게), 없는 날은 작은 흙 점
private struct PpudutMiniGarden: View {
    let snapshot: WidgetSnapshot
    let flower: GardenFlower
    let theme: AppTheme

    var body: some View {
        let cells: [Int?] = Array(repeating: nil, count: snapshot.leadingBlanks) + snapshot.monthDayCounts.map { Optional($0) }
        let rows = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<min($0 + 7, cells.count)]) }
        let garden = TCFlowerPalette.garden(theme: theme)
        VStack(spacing: 1) {
            ForEach(rows.indices, id: \.self) { rowIndex in
                HStack(spacing: 1) {
                    ForEach(0..<7, id: \.self) { column in
                        let value = column < rows[rowIndex].count ? rows[rowIndex][column] : nil
                        ZStack {
                            if let count = value {
                                if count > 0 {
                                    FlowerHeadView(flower: flower, openness: count >= 3 ? 1 : (count == 2 ? 0.8 : 0.55), theme: theme)
                                        .scaleEffect(count >= 3 ? 1 : (count == 2 ? 0.82 : 0.64))
                                } else {
                                    Circle()
                                        .fill(garden.soil)
                                        .frame(width: 5, height: 5)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .padding(TCSpacing.xxs)
        .background(RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous).fill(garden.ground))
    }
}

// MARK: - 잠금 화면

/// 잠금 화면 원형: 오늘 N/3 + 꽃. 잠금 화면은 시스템이 한 가지 색으로 칠한다.
struct PpudutLockCircularView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(spacing: 0) {
            FlowerHeadView(flower: snapshot.flower(), openness: snapshot.todayCount > 0 ? 1 : 0.5, theme: .lilac)
                .frame(width: 22, height: 22)
            Text(DailyCheerGoal.counterText(snapshot.todayCount))
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("오늘의 뿌듯 \(snapshot.todayCount)개, \(DailyCheerGoal.counterAccessibilityValue(snapshot.todayCount))")
    }
}

/// 잠금 화면 사각형: 오늘의 뿌듯 N/3 + 짧은 문구
struct PpudutLockRectangularView: View {
    let snapshot: WidgetSnapshot

    /// 하루 목표 (세 번 칭찬하기) — 홈의 3칸과 같은 값
    static let dailyGoal = DailyCheerGoal.target

    static func shortCheer(todayCount: Int) -> String {
        switch todayCount {
        case 0: return String(localized: "첫 뿌듯을 남겨 볼까요?", bundle: .l10n, locale: L10n.locale)
        case 1: return String(localized: "좋은 시작이에요", bundle: .l10n, locale: L10n.locale)
        case 2: return String(localized: "하나만 더 남겨 봐요", bundle: .l10n, locale: L10n.locale)
        case 3: return String(localized: "오늘 목표를 채웠어요", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "오늘 \(todayCount)개, 목표를 넘었어요", bundle: .l10n, locale: L10n.locale)
        }
    }

    var body: some View {
        let shown = DailyCheerGoal.filled(snapshot.todayCount)
        HStack(spacing: 6) {
            FlowerHeadView(flower: snapshot.flower(), openness: snapshot.todayCount > 0 ? 1 : 0.5, theme: .lilac)
                .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 1) {
                Text("오늘의 뿌듯 \(shown)/\(Self.dailyGoal)")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(Self.shortCheer(todayCount: snapshot.todayCount))
                    .font(.system(.caption))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("오늘의 뿌듯 \(snapshot.todayCount)개, 목표 \(Self.dailyGoal)개. \(Self.shortCheer(todayCount: snapshot.todayCount))")
    }
}

// MARK: - 바탕

/// 홈 화면 위젯 바탕: 테마 파스텔 그라데이션
struct PpudutWidgetBackground: View {
    let theme: AppTheme

    var body: some View {
        LinearGradient(colors: [theme.palette.accentSoft, theme.palette.background],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
