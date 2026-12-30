import SwiftUI
import UIKit

/// '빠른 뿌듯 칩' 카드. 홈에서 쓴다.
///
/// 칩을 한 번 누르면 그 문구로 오늘의 뿌듯이 바로 저장된다. (글로 쓰지 않아도 됨)
/// 저장되면 가벼운 진동과 함께 칩이 잠깐 진해지고, 카드 위에 "+1 뿌듯" 이 잠깐 나타난다.
/// 목록 끝의 `+ 추가` 점선 칩으로 나만의 칩을 만들고, 칩을 길게 누르면 수정·숨기기·삭제할 수 있다.
struct QuickPraiseChipsSection: View {
    @Environment(PraiseStore.self) private var store
    @Environment(QuickChipStore.self) private var chipStore

    /// 열려 있는 칩 만들기·수정 시트
    @State private var editing: QuickChipEditorSheet.Mode?
    /// 칩을 숨기거나 지울 수 없을 때 안내
    @State private var notice: String?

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
                    ForEach(chipStore.visibleChips) { chip in
                        QuickChipButton(chip: chip, isJustAdded: lastAdded?.id == chip.id) {
                            add(chip)
                        }
                        .contextMenu { menu(for: chip) }
                    }
                    AddQuickChipButton {
                        editing = .add
                    }
                }

                if let notice {
                    Text(notice)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.secondaryStrong)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("quickChip.notice")
                }

                Text("같은 칩을 여러 번 눌러도 돼요. 결산에서 '가장 많이 한 뿌듯' 순위로 모아 드려요. 칩을 길게 누르면 고치거나 지울 수 있어요.")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .sheet(item: $editing) { mode in
            QuickChipEditorSheet(mode: mode)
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

    /// 칩을 길게 눌렀을 때 메뉴
    @ViewBuilder
    private func menu(for chip: QuickPraiseChip) -> some View {
        Button {
            editing = .edit(chip)
        } label: {
            Label("칩 수정", systemImage: "pencil")
        }
        if chip.isBuiltIn {
            Button {
                hide(chip)
            } label: {
                Label("칩 숨기기", systemImage: "eye.slash")
            }
        } else {
            Button(role: .destructive) {
                remove(chip)
            } label: {
                Label("칩 삭제", systemImage: "trash")
            }
        }
    }

    private func hide(_ chip: QuickPraiseChip) {
        withAnimation {
            notice = chipStore.setHidden(true, id: chip.id) ? nil : String(localized: "빠른 칩은 하나 이상 남겨 둬야 해요.", bundle: .l10n, locale: L10n.locale)
        }
    }

    private func remove(_ chip: QuickPraiseChip) {
        withAnimation {
            notice = chipStore.delete(id: chip.id) ? nil : String(localized: "빠른 칩은 하나 이상 남겨 둬야 해요.", bundle: .l10n, locale: L10n.locale)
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

/// 칩 하나. 눌렀을 때 잠깐 진한 색으로 바뀐다. 색을 따로 고른 칩은 그 색, 아니면 지금 테마 색.
struct QuickChipButton: View {
    let chip: QuickPraiseChip
    let isJustAdded: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            QuickChipCapsule(chip: chip, isHighlighted: isJustAdded)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(chip.title)
        .accessibilityHint("눌러서 오늘의 뿌듯으로 남겨요. 길게 누르면 고치거나 지울 수 있어요")
        .accessibilityIdentifier("quickChip.\(chip.id)")
    }
}

/// 칩 모양 (홈 칩, 칩 만들기 미리보기, 칩 관리 목록에서 같이 쓴다)
struct QuickChipCapsule: View {
    let chip: QuickPraiseChip
    var isHighlighted: Bool = false

    private var accent: Color { chip.tintTheme?.palette.accent ?? TCColor.accent }
    private var soft: Color { chip.tintTheme?.palette.accentSoft ?? TCColor.accentSoft }
    private var border: Color { chip.tintTheme?.palette.accentBorder ?? TCColor.accentBorder }

    var body: some View {
        HStack(spacing: TCSpacing.xxs) {
            Image(systemName: chip.systemImage)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isHighlighted ? .white : accent)
            Text(chip.title)
                .font(TCFont.caption.weight(.semibold))
                .foregroundStyle(isHighlighted ? .white : TCColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, TCSpacing.xs)
        .padding(.vertical, TCSpacing.xs)
        .background(
            Capsule().fill(isHighlighted ? accent : soft)
        )
        .overlay(
            Capsule().stroke(isHighlighted ? Color.clear : border, lineWidth: 1)
        )
        .scaleEffect(isHighlighted ? 0.95 : 1)
        .contentShape(Capsule())
    }
}

/// 칩 목록 끝의 '+ 추가' 점선 칩
private struct AddQuickChipButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: TCSpacing.xxs) {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                Text("추가")
                    .font(TCFont.caption.weight(.semibold))
            }
            .foregroundStyle(TCColor.accent)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, TCSpacing.xs)
            .padding(.vertical, TCSpacing.xs)
            .background(
                Capsule().strokeBorder(TCColor.accent, style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("빠른 칩 추가")
        .accessibilityHint("나만의 빠른 뿌듯 칩을 만들어요")
        .accessibilityIdentifier("quickChip.add")
    }
}

#Preview {
    ScrollView {
        QuickPraiseChipsSection()
            .padding()
    }
    .tcScreenBackground()
    .environment(PraiseStore(repository: InMemoryPraiseRepository()))
    .environment(QuickChipStore.shared)
}
