import Foundation

/// 홈·기록하기 탭의 '빠른 뿌듯 칩'.
///
/// 글을 쓰지 않아도 탭 한 번으로 오늘의 뿌듯을 남길 수 있게 하는 짧은 문장 묶음이다.
/// 칩을 누르면 칩의 `title` 이 그대로 기록 내용이 되고, `category` 가 함께 저장된다.
/// (같은 칩을 여러 번 누르면 그만큼 기록이 쌓이고, 결산의 '가장 많이 한 뿌듯' 순위에 반영된다.)
///
/// 저장되는 값은 `PraiseEntry.content` 이므로, 나중에 문구를 바꾸면 이미 남긴 기록의
/// 내용은 바뀌지 않는다. 그러니 한 번 정한 문구는 가급적 그대로 둔다.
struct QuickPraiseChip: Identifiable, Hashable {
    /// 저장·테스트에 쓰는 고정 식별자 (화면 문구를 바꿔도 그대로 둔다)
    let id: String
    /// 기록 내용이 되는 짧은 문장
    let title: String
    /// 함께 저장하는 카테고리
    let category: PraiseCategory

    /// 칩 앞에 붙는 아이콘 (카테고리 아이콘을 그대로 쓴다)
    var systemImage: String { category.systemImage }

    /// 화면에 보여 주는 순서. 자주 쓰는 순서대로 둔다.
    static let all: [QuickPraiseChip] = [
        QuickPraiseChip(id: "water", title: "물 한 잔 마심", category: .selfCare),
        QuickPraiseChip(id: "task", title: "할 일 1개 끝냄", category: .effort),
        QuickPraiseChip(id: "walk", title: "운동·산책함", category: .effort),
        QuickPraiseChip(id: "rest", title: "제때 쉼", category: .rest),
        QuickPraiseChip(id: "wake", title: "일찍 일어남", category: .selfCare),
        QuickPraiseChip(id: "held", title: "감정 참고 넘김", category: .courage),
        QuickPraiseChip(id: "kind", title: "친절했음", category: .kindness),
        QuickPraiseChip(id: "learn", title: "새로 배움", category: .growth),
    ]

    /// id 로 칩을 찾는다. 없으면 nil.
    static func chip(id: String) -> QuickPraiseChip? {
        all.first { $0.id == id }
    }
}
