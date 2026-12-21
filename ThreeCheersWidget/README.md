# ThreeCheersWidget — 홈 화면 위젯 「뿌듯」

WidgetKit 앱 확장 `PpudutWidget` 코드입니다. `WidgetBundle` 에 위젯 4종이 있습니다.

| 위젯 (kind) | 크기 | 내용 | 편집 옵션 |
|---|---|---|---|
| 오늘의 뿌듯 (`PpudutWidget`) | 작은 · 중간 | 작은: 오늘 N개·꽃 / 중간: 오늘의 기록 최대 3줄 + [+ 쓰기] | 색, 누르면 열 화면(기본 바로 쓰기) |
| 빠른 뿌듯 | 중간 | 오늘 N개 + [+ 쓰기] + 칩 3개 (누르면 앱을 열지 않고 저장) | 색, 칩 1·2·3 (기본 칩 + 앱에서 직접 만든 칩 중 선택) |
| 이달의 정원 | 작은 · 중간 | 작은: 이달의 꽃 / 중간: 미니 달력 정원 | 색, 누르면 열 화면(기본 이달의 정원) |
| 잠금 화면 | 원형 · 사각 | "오늘의 뿌듯 N/3" | 누르면 열 화면 |

- 편집 옵션: `PpudutWidgetIntents.swift` 의 `WidgetConfigurationIntent` 들. 빠른 칩은 `QuickChipEntity`(AppEntity)로, App Group UserDefaults 의 칩 목록(`QuickChipStore`)을 그때그때 읽어 숨긴 칩은 빼고 보여 준다. 고른 칩을 앱에서 지우거나 숨기면 다른 칩으로 채운다. 색은 앱 테마 따르기·라일락·연핑크·연블루·연두·레몬
- 열리는 주소: `ppudut://write`(홈 + 글 작성 시트), `ppudut://home`, `ppudut://garden`(결산 월간 정원)
- 빠른 칩 저장: 위젯 확장은 SwiftData 를 열지 않는다. `QuickPraiseIntent` 가 App Group 의
  `widget-quick-inbox.json`(`WidgetQuickPraiseInbox`)에 칩을 적고 요약 개수를 바로 올린 뒤 위젯을 새로 그린다.
  앱이 켜질 때 받은 편지함을 읽어 기록으로 옮긴다(`PraiseStore.importWidgetQuickPraises`).

- 화면: `ThreeCheers.swiftpm/Features/Widget/PpudutWidgetViews.swift` (앱 설정의 위젯 미리보기와 같은 화면)
- 데이터: 앱이 기록·테마가 바뀔 때마다 App Group `group.com.ppudut.app` 폴더에
  `widget-snapshot.json`(`WidgetSnapshot`)을 남기고 `WidgetCenter.shared.reloadAllTimelines()` 를 부른다.
  위젯은 이 요약만 읽는다 (앱의 SwiftData 저장소를 직접 열지 않음). 요약이 없으면 0개로 보여 준다.
- 색: 위젯 편집에서 고른 색, '앱 테마 따르기'면 앱에서 고른 테마(요약의 `themeRaw`). 꽃은 그 달의 꽃씨(요약의 `flowerRaw`)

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
