import SwiftUI

/// 칭찬 기록 한 건을 보여 주는 카드 행. 홈·캘린더에서 공통 사용.
struct PraiseRow: View {
    let entry: PraiseEntry

    var body: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.xs) {
                HStack(spacing: TCSpacing.xs) {
                    if let category = entry.category {
                        CategoryChip(category: category)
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

/// 카테고리 표시용 작은 칩
struct CategoryChip: View {
    let category: PraiseCategory
    var isSelected: Bool = true

    var body: some View {
        Label(category.label, systemImage: category.systemImage)
            .font(TCFont.caption.weight(.semibold))
            .foregroundStyle(isSelected ? TCColor.secondaryStrong : TCColor.inkSecondary)
            .padding(.horizontal, TCSpacing.xs)
            .padding(.vertical, TCSpacing.xxs)
            .background(
                Capsule().fill(isSelected ? TCColor.secondarySoft : TCColor.surfaceMuted)
            )
    }
}
