import SwiftUI

/// 뿌듯 타이포그래피 토큰.
/// 제목에는 앱에 함께 넣은 둥근 고딕(나눔스퀘어라운드)을 쓴다.
/// 모두 Dynamic Type 텍스트 스타일 기반이라 사용자의 글자 크기 설정을 따른다.
enum TCFont {
    /// 앱에 넣은 폰트 파일의 PostScript 이름. `TCFontLoader` 가 앱 시작 시 등록한다.
    enum Name {
        /// 나눔스퀘어라운드 ExtraBold — 화면 대표 제목
        static let roundedExtraBold = "NanumSquareRoundEB"
        /// 나눔스퀘어라운드 Bold — 섹션·카드 제목
        static let roundedBold = "NanumSquareRoundB"
    }

    /// "TODAY" 같은 작은 영문 레이블. `.tracking(TCFont.eyebrowTracking)` 과 함께 쓴다.
    static let eyebrow = Font.system(.caption, design: .default, weight: .semibold)
    static let eyebrowTracking: CGFloat = 2

    /// 화면 대표 제목 (둥근 고딕 · ExtraBold)
    static let display = Font.custom(Name.roundedExtraBold, size: 34, relativeTo: .largeTitle)
    /// 섹션·카드 제목 (둥근 고딕 · Bold)
    static let title = Font.custom(Name.roundedBold, size: 20, relativeTo: .title3)
    /// 큰 숫자 (기록 개수 등)
    static let number = Font.system(.largeTitle, design: .rounded, weight: .bold)

    static let headline = Font.system(.headline, design: .default, weight: .semibold)
    static let body = Font.system(.body)
    static let callout = Font.system(.callout)
    static let caption = Font.system(.caption)
    /// 그래프 눈금·작은 범례
    static let micro = Font.system(.caption2)
    /// 결산 타일의 중간 크기 숫자
    static let numberSmall = Font.system(.title2, design: .rounded, weight: .bold)
}
