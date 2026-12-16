import SwiftUI

/// 칭찬셋 타이포그래피 토큰.
/// 모두 Dynamic Type 텍스트 스타일 기반이라 사용자의 글자 크기 설정을 따른다.
enum TCFont {
    /// "TODAY'S PRAISE" 같은 작은 영문 레이블. `.tracking(TCFont.eyebrowTracking)` 과 함께 쓴다.
    static let eyebrow = Font.system(.caption, design: .default, weight: .semibold)
    static let eyebrowTracking: CGFloat = 2

    /// 화면 대표 제목 (감성적인 세리프)
    static let display = Font.system(.largeTitle, design: .serif, weight: .bold)
    /// 섹션·카드 제목
    static let title = Font.system(.title3, design: .serif, weight: .semibold)
    /// 큰 숫자 (기록 개수 등)
    static let number = Font.system(.largeTitle, design: .rounded, weight: .bold)

    static let headline = Font.system(.headline, design: .default, weight: .semibold)
    static let body = Font.system(.body)
    static let callout = Font.system(.callout)
    static let caption = Font.system(.caption)
}
