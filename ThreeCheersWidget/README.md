# ThreeCheersWidget — 홈 화면 위젯 「뿌듯」

WidgetKit 앱 확장 `PpudutWidget` 코드입니다. 작은 크기(오늘의 뿌듯 N개 · 날짜 · 응원 · 오늘의 꽃)와
중간 크기(이번 달 미니 정원 · 이번 달 N일 기록)를 지원합니다.

- 화면: `ThreeCheers.swiftpm/Features/Widget/PpudutWidgetViews.swift` (앱 설정의 위젯 미리보기와 같은 화면)
- 데이터: 앱이 기록·테마가 바뀔 때마다 App Group `group.com.ppudut.app` 폴더에
  `widget-snapshot.json`(`WidgetSnapshot`)을 남기고 `WidgetCenter.shared.reloadAllTimelines()` 를 부른다.
  위젯은 이 요약만 읽는다 (앱의 SwiftData 저장소를 직접 열지 않음). 요약이 없으면 0개로 보여 준다.
- 누르면: 작은 위젯 `ppudut://home`, 중간 위젯 `ppudut://summary`
- 색: 앱에서 고른 테마(요약의 `themeRaw`)로 그린다.

## 빌드
- **Swift Playgrounds 는 앱 확장을 만들 수 없어** iPad·Playgrounds 로 올린 앱에는 위젯이 들어가지 않습니다.
- GitHub Actions 의 Xcode 빌드(`ci/project.yml`, XcodeGen)에는 `PpudutWidget` 타깃이 앱에 포함되어 컴파일·UI 테스트됩니다
  (서명 없는 시뮬레이터 빌드).

## 실기기(TestFlight)에 넣으려면 — Mac(클라우드 Mac 포함) + 유료 개발자 계정 필요
1. Apple Developer 에서 App Group `group.com.ppudut.app` 을 만들고, 앱 ID(`com.threecheers.app`)와
   위젯 ID(`com.threecheers.app.widget`) 모두에 App Groups 기능을 켜고 이 그룹을 연결한다.
2. Mac 에서 `brew install xcodegen && cd ci && xcodegen generate` 로 프로젝트를 만들거나,
   같은 설정으로 Xcode 프로젝트를 만든다. 두 타깃에 팀(Team)을 지정하고 서명한다.
3. Archive → App Store Connect 업로드 → TestFlight 로 설치한 뒤 홈 화면에서 위젯을 추가해 확인한다.
