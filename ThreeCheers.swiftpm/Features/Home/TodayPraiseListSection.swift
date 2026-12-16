import SwiftUI

/// 오늘 작성한 칭찬 목록. 기록이 없으면 빈 상태를 보여 준다.
struct TodayPraiseListSection: View {
    let entries: [PraiseEntry]
    let onDelete: (PraiseEntry) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: TCSpacing.sm) {
            HStack {
                Text("오늘 남긴 뿌듯")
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
                        title: "아직 오늘의 뿌듯 기록이 없어요",
                        message: "물 한 잔 챙겨 마신 것도 뿌듯한 일이에요.\n첫 뿌듯함을 남겨 보세요."
                    )
                }
            } else {
                // 홈·결산은 화면이 길어져도 행이 바로 찾을 수 있게 일반 스택을 쓴다.
                // (하루 기록은 보통 몇 개라 성능 부담이 없다)
                VStack(spacing: TCSpacing.sm) {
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
