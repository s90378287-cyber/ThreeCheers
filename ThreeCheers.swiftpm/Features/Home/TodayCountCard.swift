import SwiftUI

/// 홈의 '오늘의 뿌듯 3칸' 카드.
///
/// 하루 세 번 나를 칭찬하는 앱의 중심. 오늘 남긴 기록을 왼쪽부터 남긴 순서대로 3칸에 채운다.
/// 빈 칸을 누르면 글 기록 시트가 열린다. 4개 이상 기록해도 막지 않고 3칸은 다 찬 채로 두며,
/// 나머지는 아래 '오늘 남긴 뿌듯' 목록에서 보인다. 오른쪽 위 꽃은 정원·캘린더와 같은 0·1·2·3 단계로 자란다.
struct TodayCountCard: View {
    let entries: [PraiseEntry]
    let flower: GardenFlower
    let onAdd: () -> Void

    private var count: Int { entries.count }
    private var filled: Int { DailyCheerGoal.filled(count) }
    private var slots: [PraiseEntry?] { DailyCheerGoal.slotEntries(entries) }

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                header
                HStack(alignment: .top, spacing: TCSpacing.xs) {
                    ForEach(Array(slots.enumerated()), id: \.offset) { index, entry in
                        TodayCheerSlot(index: index, entry: entry, onAdd: onAdd)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                Text(DailyCheerGoal.hint(count))
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .contentTransition(.opacity)
            }
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.62), value: slots.map { $0?.id })
        // 칸이 새로 채워질 때만 가볍게 (지울 때는 울리지 않는다)
        .sensoryFeedback(.impact(weight: .light), trigger: filled) { old, new in new > old }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.todaySlots")
    }

    private var header: some View {
        HStack(alignment: .center, spacing: TCSpacing.xs) {
            Text("오늘의 뿌듯")
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)
            Spacer(minLength: 0)
            GardenPlotView(flower: flower, count: filled, seed: 2)
                .frame(width: 30, height: 30)
                .accessibilityHidden(true)
            HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xxs) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(filled)")
                        .font(TCFont.numberSmall)
                        .foregroundStyle(TCColor.accent)
                        .contentTransition(.numericText())
                    Text("/\(DailyCheerGoal.target)")
                        .font(TCFont.headline)
                        .foregroundStyle(TCColor.inkSecondary)
                }
                if let extra = DailyCheerGoal.extraText(count) {
                    Text(extra)
                        .font(TCFont.micro)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }
            // 자동 테스트가 이 글에서 오늘 개수를 읽는다 (숫자는 오늘 전체 개수 하나만 넣는다)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("오늘의 뿌듯 \(count)개")
            .accessibilityValue(DailyCheerGoal.counterAccessibilityValue(count))
            .accessibilityIdentifier("home.todayCount")
        }
    }
}

/// 3칸 중 한 칸. 채운 칸은 번호 + 내용 + 카테고리 색 점, 빈 칸은 점선 + '+'.
private struct TodayCheerSlot: View {
    let index: Int
    let entry: PraiseEntry?
    let onAdd: () -> Void

    private let minHeight: CGFloat = 88
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
    }

    var body: some View {
        Group {
            if let entry {
                filledSlot(entry)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            } else {
                emptySlot
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("home.todaySlot.\(index + 1)")
    }

    private func filledSlot(_ entry: PraiseEntry) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.xxs) {
            HStack(spacing: 0) {
                Text("\(index + 1)")
                    .font(TCFont.micro.weight(.bold))
                    .foregroundStyle(TCColor.surface)
                    .frame(width: 20, height: 20)
                    .background(Circle().fill(TCColor.accent))
                Spacer(minLength: 0)
                Circle()
                    .fill(entry.categoryItem?.color ?? TCColor.category(nil))
                    .frame(width: 8, height: 8)
            }
            Text(entry.displayContent)
                .font(TCFont.caption)
                .foregroundStyle(TCColor.ink)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
        }
        .padding(TCSpacing.xs)
        .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: .infinity, alignment: .topLeading)
        .background(shape.fill(TCColor.accentSoft))
        .overlay(shape.strokeBorder(TCColor.accentMid, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(DailyCheerGoal.slotAccessibilityLabel(index: index, content: entry.displayContent))
    }

    private var emptySlot: some View {
        Button(action: onAdd) {
            VStack(spacing: TCSpacing.xxs) {
                Image(systemName: "plus")
                    .font(TCFont.headline)
                Text("오늘의 칭찬")
                    .font(TCFont.micro)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(TCColor.accent)
            .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: .infinity)
            .background(shape.fill(TCColor.surfaceMuted))
            .overlay(shape.strokeBorder(TCColor.cardBorder, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(DailyCheerGoal.slotAccessibilityLabel(index: index, content: nil))
        .accessibilityHint("눌러서 오늘의 칭찬을 글로 남겨요")
    }
}

#Preview("오늘의 뿌듯 3칸 - 예시") {
    VStack(spacing: TCSpacing.md) {
        TodayCountCard(entries: [], flower: .sunflower, onAdd: {})
        TodayCountCard(entries: Array(PreviewSamples.todayEntries.prefix(2)), flower: .sunflower, onAdd: {})
        TodayCountCard(entries: PreviewSamples.todayEntries, flower: .sunflower, onAdd: {})
    }
    .padding()
    .tcScreenBackground()
}

/// 미리보기에서만 쓰는 예시 기록 (앱 실행 경로에서는 쓰지 않음)
private enum PreviewSamples {
    static let todayEntries = [
        PraiseEntry(content: "물 한 잔 마심", category: .selfCare, createdAt: Date.now.addingTimeInterval(-3_600)),
        PraiseEntry(content: "회의에서 내 의견을 또박또박 말했어요", category: .courage, createdAt: Date.now.addingTimeInterval(-1_800)),
        PraiseEntry(content: "제때 쉼", category: .rest, createdAt: Date.now.addingTimeInterval(-600)),
        PraiseEntry(content: "운동·산책함", category: .effort),
    ]
}
