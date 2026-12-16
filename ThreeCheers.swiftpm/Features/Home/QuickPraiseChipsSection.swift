import SwiftUI
import UIKit

/// '빠른 뿌듯 칩' 카드. 홈과 기록하기 탭에서 함께 쓴다.
///
/// 칩을 한 번 누르면 그 문구로 오늘의 뿌듯이 바로 저장된다. (글로 쓰지 않아도 됨)
/// 저장되면 가벼운 진동과 함께 칩이 잠깐 진해지고, 카드 위에 "+1 뿌듯" 이 잠깐 나타난다.
struct QuickPraiseChipsSection: View {
    @Environment(PraiseStore.self) private var store

    /// 방금 누른 칩 (잠깐 강조 표시)
    @State private var lastAdded: QuickPraiseChip?
    /// 강조 표시를 지우는 타이머를 다시 걸기 위한 값
    @State private var feedbackToken = 0

    private let columns = [GridItem(.adaptive(minimum: 96), spacing: TCSpacing.xs)]

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.sm) {
                header

                LazyVGrid(columns: columns, spacing: TCSpacing.xs) {
                    ForEach(QuickPraiseChip.all) { chip in
                        QuickChipButton(chip: chip, isJustAdded: lastAdded?.id == chip.id) {
                            add(chip)
                        }
                    }
                }

                Text("같은 칩을 여러 번 눌러도 돼요. 결산에서 '가장 많이 한 뿌듯' 순위로 모아 드려요.")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .task(id: feedbackToken) {
            guard feedbackToken > 0 else { return }
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.easeOut(duration: 0.2)) { lastAdded = nil }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xxs) {
            HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xs) {
                Text("빠른 뿌듯")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)

                Spacer(minLength: 0)

                if let lastAdded {
                    Text("\(lastAdded.title) +1")
                        .font(TCFont.caption.weight(.semibold))
                        .foregroundStyle(TCColor.accent)
                        .padding(.horizontal, TCSpacing.xs)
                        .padding(.vertical, TCSpacing.xxs)
                        .background(Capsule().fill(TCColor.accentSoft))
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                        .accessibilityIdentifier("quickChip.feedback")
                }
            }

            Text("글을 쓰지 않아도 괜찮아요. 한 번 눌러서 오늘의 뿌듯으로 남겨 보세요.")
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func add(_ chip: QuickPraiseChip) {
        guard store.add(chip) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) {
            lastAdded = chip
        }
        feedbackToken += 1
    }
}

/// 칩 하나. 눌렀을 때 잠깐 진한 색으로 바뀐다.
private struct QuickChipButton: View {
    let chip: QuickPraiseChip
    let isJustAdded: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: TCSpacing.xxs) {
                Image(systemName: chip.systemImage)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isJustAdded ? .white : TCColor.accent)
                Text(chip.title)
                    .font(TCFont.caption.weight(.semibold))
                    .foregroundStyle(isJustAdded ? .white : TCColor.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, TCSpacing.xs)
            .padding(.vertical, TCSpacing.xs)
            .background(
                Capsule().fill(isJustAdded ? TCColor.accent : TCColor.accentSoft)
            )
            .overlay(
                Capsule().stroke(isJustAdded ? Color.clear : TCColor.accentBorder, lineWidth: 1)
            )
            .scaleEffect(isJustAdded ? 0.95 : 1)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(chip.title)
        .accessibilityHint("눌러서 오늘의 뿌듯으로 남겨요")
        .accessibilityIdentifier("quickChip.\(chip.id)")
    }
}

#Preview {
    ScrollView {
        QuickPraiseChipsSection()
            .padding()
    }
    .tcScreenBackground()
    .environment(PraiseStore(repository: InMemoryPraiseRepository()))
}
