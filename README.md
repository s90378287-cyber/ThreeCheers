# ThreeCheers — 칭찬셋

오늘의 나를 칭찬하는 기록 앱 (iOS, SwiftUI)

> ⚠️ 현재 상태: 코드 작성 단계. **Mac/Xcode 에서 아직 빌드하지 않았습니다.**
> 검증 현황은 [docs/VERIFICATION.md](docs/VERIFICATION.md) 를 보세요.

## 지금 들어 있는 것
- 하단 5개 탭: 홈 · 캘린더 · 기록하기 · 결산 · 설정
- 텍스트 칭찬 작성 (카테고리 선택), 오늘 목록·개수, 길게 눌러 삭제
- 캘린더에 기록한 날 표시, 결산(이번 주/이번 달)
- 공통 디자인 시스템 (`ThreeCheers/DesignSystem`)
- **임시 저장(메모리)**: 앱을 완전히 종료하면 기록이 사라집니다

## 준비 중 (UI에서 비활성 + "준비 중" 표시)
음성 기록 · 한국어 음성 인식 · 기기 저장(SwiftData) · iCloud 동기화 · 위젯 · 알림

## Mac 에서 실행하기
```bash
brew install xcodegen
```
```bash
xcodegen generate
```
```bash
open ThreeCheers.xcodeproj
```
그다음 Xcode 에서 Signing 팀을 선택하고 `project.yml` 의 번들 ID를 본인 것으로 바꾼 뒤 실행합니다.

## iPad Swift Playgrounds 에서 미리 보기
1. Playgrounds 에서 새 **App** 프로젝트를 만든다.
2. `ThreeCheers/` 아래 `.swift` 파일을 모두 추가한다 (`Resources/` 폴더 제외).
3. Playgrounds 가 만든 기본 `MyApp.swift`·`ContentView.swift` 는 삭제한다 (`@main` 이 두 개가 되면 안 됨).
4. 실행한다.

## 웹 디자인 미리보기
`WebPreview/index.html` 을 브라우저로 엽니다. 실제 SwiftUI 실행이 아니라 디자인 확인용입니다.

## 폴더 구조
[CLAUDE.md](CLAUDE.md) 참고.
