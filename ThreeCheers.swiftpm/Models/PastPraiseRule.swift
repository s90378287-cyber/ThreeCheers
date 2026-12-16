import Foundation

/// 홈에 "그때의 뿌듯"(예전 기록 하나)을 보여 주는 규칙.
///
/// - 기록이 `minimumEntries`(기본 30개) 이상 쌓이면, 앱을 열 때마다 예전 기록 하나를 무작위로 고른다.
/// - "예전" 기록이므로 기본은 오늘 남긴 기록을 고르지 않는다.
/// - 고른 기록은 앱을 다시 열 때까지 바뀌지 않는다. 그 기록을 지우면 다른 기록을 다시 고른다.
struct PastPraiseRule {
    /// 이 개수 이상 기록이 쌓여야 보여 준다
    var minimumEntries: Int = 30
    /// 오늘 남긴 기록도 고를지 (자동 테스트용. 앱에서는 false)
    var includesToday: Bool = false

    static let standard = PastPraiseRule()

    /// 조건에 맞으면 고를 수 있는 기록들을 돌려준다. 조건이 안 되면 빈 배열.
    func candidates(from entries: [PraiseEntry], calendar: Calendar, now: Date = .now) -> [PraiseEntry] {
        guard entries.count >= minimumEntries else { return [] }
        if includesToday { return entries }
        let startOfToday = calendar.startOfDay(for: now)
        return entries.filter { $0.createdAt < startOfToday }
    }
}
