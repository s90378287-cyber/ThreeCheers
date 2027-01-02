import Foundation

/// 결산의 '가장 많이 한 뿌듯 Top 3'.
///
/// 기간 안의 기록을 내용(문구)으로 묶어서, 같은 뿌듯을 몇 번 남겼는지 센다.
/// 빠른 뿌듯 칩으로 남긴 기록은 문구가 같아서 그대로 순위로 쌓인다.
///
/// 기본 빠른 칩으로 남긴 기록은 한국어·영어로 남긴 것을 같은 칩(id)으로 합쳐 세고, 지금 앱 언어 문구로 보여 준다.
/// 직접 쓴 글은 번역하지 않는다 (지금 언어의 기본 칩 문구와 글자가 똑같을 때만 같은 줄로 센다).
///
/// 순서: 개수 많은 순 → 같으면 최근에 남긴 순 → 그래도 같으면 문구 순.
/// (화면과 분리된 순수 계산이라 `DebugSelfTest` 에서도 그대로 검사한다.)
struct PraiseRanking {
    struct Item: Identifiable, Equatable {
        /// 묶음 식별자 (기본 칩은 "chip:<id>", 그 밖에는 정리한 문구)
        let key: String
        /// 묶인 기록의 대표 문구 (앞뒤 공백·연속 공백을 정리한 값, 기본 칩은 지금 앱 언어 문구)
        let title: String
        /// 그 문구로 남긴 기록 수
        let count: Int
        /// 가장 최근 기록의 카테고리
        let category: PraiseCategory?
        /// 가장 최근 기록의 나만의 카테고리 id (`category` 와 둘 중 하나만)
        var customCategoryID: String? = nil
        /// 가장 최근에 남긴 시각
        let lastCreatedAt: Date

        var id: String { key }
    }

    /// 앞뒤 공백을 지우고, 사이의 연속된 공백(줄바꿈 포함)을 한 칸으로 줄인다.
    static func normalizedTitle(_ content: String) -> String {
        content
            .split(whereSeparator: { $0.isWhitespace })
            .joined(separator: " ")
    }

    /// 개수 많은 순으로 최대 `limit` 개를 돌려준다.
    static func top(_ limit: Int = 3, from entries: [PraiseEntry]) -> [Item] {
        guard limit > 0 else { return [] }

        // 지금 언어의 기본 칩 문구 → id (직접 쓴 글이 그 문구와 똑같으면 같은 줄로 센다)
        var currentBuiltInTitles: [String: String] = [:]
        for id in QuickPraiseChip.builtInTitleKeys.keys {
            if let title = QuickPraiseChip.currentBuiltInTitle(id: id) {
                currentBuiltInTitles[normalizedTitle(title)] = id
            }
        }

        var groups: [String: [PraiseEntry]] = [:]
        var titles: [String: String] = [:]
        for entry in entries {
            let title = normalizedTitle(entry.content)
            guard !title.isEmpty else { continue }
            let key: String
            if let id = entry.builtInChipID ?? currentBuiltInTitles[title] {
                key = "chip:\(id)"
                titles[key] = QuickPraiseChip.currentBuiltInTitle(id: id).map(normalizedTitle) ?? title
            } else {
                key = title
                titles[key] = title
            }
            groups[key, default: []].append(entry)
        }

        let items: [Item] = groups.compactMap { key, grouped in
            guard let latest = grouped.max(by: { $0.createdAt < $1.createdAt }) else { return nil }
            return Item(
                key: key,
                title: titles[key] ?? key,
                count: grouped.count,
                category: latest.category,
                customCategoryID: latest.customCategoryID,
                lastCreatedAt: latest.createdAt
            )
        }

        let sorted = items.sorted { lhs, rhs in
            if lhs.count != rhs.count { return lhs.count > rhs.count }
            if lhs.lastCreatedAt != rhs.lastCreatedAt { return lhs.lastCreatedAt > rhs.lastCreatedAt }
            return lhs.title < rhs.title
        }
        return Array(sorted.prefix(limit))
    }
}
