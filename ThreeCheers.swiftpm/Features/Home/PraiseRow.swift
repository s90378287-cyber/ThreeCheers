import SwiftUI

/// 칭찬 기록 한 건을 보여 주는 카드 행. 홈·캘린더에서 공통 사용.
struct PraiseRow: View {
    let entry: PraiseEntry

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.xs) {
                HStack(spacing: TCSpacing.xs) {
                    if let item = entry.categoryItem {
                        CategoryChip(item: item)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: entry.source.systemImage)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                        .accessibilityLabel("\(entry.source.label) 기록")
                    Text(TCDateFormat.time(entry.createdAt))
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
                Text(entry.displayContent)
                    .font(TCFont.body)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("praise.row")
    }
}

extension View {
    /// 기록 행을 길게 누르면 나오는 메뉴: 수정 · 삭제. 홈·캘린더가 함께 쓴다.
    /// UI 테스트가 메뉴 버튼 이름 "수정"·"삭제" 로 찾는다. 이름을 바꾸지 않는다.
    func praiseRowMenu(onEdit: @escaping () -> Void, onDelete: @escaping () -> Void) -> some View {
        contextMenu {
            Button(action: onEdit) {
                Label("수정", systemImage: "pencil")
            }
            Button(role: .destructive, action: onDelete) {
                Label("삭제", systemImage: "trash")
            }
        }
    }
}

/// 카테고리 표시용 작은 칩.
/// 기본 카테고리는 지금까지와 같은 테마 색, 나만의 카테고리는 고른 색(`TCColor.categoryTint`)을 옅게 깐다.
struct CategoryChip: View {
    let item: PraiseCategoryItem
    var isSelected: Bool = true

    init(item: PraiseCategoryItem, isSelected: Bool = true) {
        self.item = item
        self.isSelected = isSelected
    }

    init(category: PraiseCategory, isSelected: Bool = true) {
        self.init(item: .builtIn(category), isSelected: isSelected)
    }

    var body: some View {
        // 사용자가 쓴 이름은 번역 키가 아니라 글자 그대로
        Label {
            Text(verbatim: item.title)
        } icon: {
            Image(systemName: item.symbol)
        }
        .font(TCFont.caption.weight(.semibold))
        .foregroundStyle(foreground)
        .padding(.horizontal, TCSpacing.xs)
        .padding(.vertical, TCSpacing.xxs)
        .background(Capsule().fill(background))
    }

    private var foreground: Color {
        guard isSelected else { return TCColor.inkSecondary }
        return item.isCustom ? TCColor.ink : TCColor.secondaryStrong
    }

    private var background: Color {
        guard isSelected else { return TCColor.surfaceMuted }
        return item.isCustom ? item.color.opacity(0.32) : TCColor.secondarySoft
    }
}
