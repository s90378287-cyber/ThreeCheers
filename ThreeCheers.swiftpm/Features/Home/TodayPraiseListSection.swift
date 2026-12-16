import SwiftUI

/// 오늘 작성한 칭찬 목록. 기록이 없으면 빈 상태를 보여 준다.
struct TodayPraiseListSection: View {
    let entries: [PraiseEntry]
    let onDelete: (PraiseEntry) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.sm) {
            HStack {
                Text("오늘 남긴 칭찬")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                Spacer()
                if !entries.isEmpty {
                    Text("길게 눌러 삭제")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }

            if entries.isEmpty {
                TCCard {
                    TCEmptyState(
                        systemImage: "sparkles",
                        title: "아직 오늘의 칭찬이 없어요",
                        message: "물 한 잔 챙겨 마신 것도 칭찬받을 일이에요.\n첫 칭찬을 남겨 보세요."
                    )
                }
            } else {
                LazyVStack(spacing: TCSpacing.sm) {
                    ForEach(entries) { entry in
                        PraiseRow(entry: entry)
                            .contextMenu {
                                Button(role: .destructive) {
                                    onDelete(entry)
                                } label: {
                                    Label("삭제", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
    }
}
