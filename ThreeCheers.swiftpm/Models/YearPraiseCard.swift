import Foundation

/// 「올해의 뿌듯 카드」에 담을 값 (순수 로직, 화면 없음). 모두 그해 실제 기록에서 센 값이다.
struct YearPraiseCard: Equatable {
    let year: Int
    let total: Int
    let recordedDays: Int
    let longestStreak: Int
    /// 가장 많이 한 뿌듯 Top 3 (없으면 빈 배열)
    let top: [PraiseRanking.Item]
    let cheer: String

    var isEmpty: Bool { total == 0 }

    init(statistics: PraiseStatistics) {
        year = statistics.calendar.component(.year, from: statistics.interval.start)
        total = statistics.total
        recordedDays = statistics.recordedDays
        longestStreak = statistics.longestStreak
        top = PraiseRanking.top(3, from: statistics.entries)
        cheer = Self.cheer(total: statistics.total)
    }

    /// 모은 개수에 맞춘 응원 한 줄
    static func cheer(total: Int) -> String {
        switch total {
        case 0: return String(localized: "올해의 첫 뿌듯을 기다리고 있어요. 작은 것부터 함께 시작해요.", bundle: .l10n, locale: L10n.locale)
        case 1..<30: return String(localized: "작은 뿌듯이 모여 한 해를 따뜻하게 채웠어요.", bundle: .l10n, locale: L10n.locale)
        case 30..<100: return String(localized: "꾸준히 나를 칭찬한 한 해, 정말 멋졌어요.", bundle: .l10n, locale: L10n.locale)
        default: return String(localized: "\(total)번의 뿌듯! 올해의 나에게 큰 박수를 보내요.", bundle: .l10n, locale: L10n.locale)
        }
    }

    /// 화면 읽기용 한 줄 설명
    var spokenSummary: String {
        if isEmpty { return String(localized: "\(String(year))년 올해의 뿌듯 카드. 아직 기록이 없어요. \(cheer)", bundle: .l10n, locale: L10n.locale) }
        var text = String(localized: "\(String(year))년 올해의 뿌듯 카드. 뿌듯 \(total)개, 기록한 날 \(recordedDays)일, 가장 길게 \(longestStreak)일 연속.", bundle: .l10n, locale: L10n.locale)
        if !top.isEmpty {
            let ranks = top.enumerated().map { String(localized: "\($0.offset + 1)위 \($0.element.title)", bundle: .l10n, locale: L10n.locale) }.joined(separator: ", ")
            text += " " + String(localized: "가장 많이 한 뿌듯: \(ranks).", bundle: .l10n, locale: L10n.locale)
        }
        return text + " \(cheer)"
    }
}
