# CLAUDE.md — ThreeCheers (앱 이름: 뿌듯)

> 이 파일은 초안이다. 별도로 작성한 "마스터 지침"이 있으면 이 내용을 그것으로 교체하거나 합친다.

## 프로젝트 개요
- 프로젝트명: **ThreeCheers** / 앱 표시 이름: **뿌듯**
- 하루의 뿌듯을 남기는 기록 iOS 네이티브 앱 (SwiftUI)
- 최소 지원: iOS 17 (SwiftData, Observation 사용)
- 저장: SwiftData 로 기기에 저장 (iCloud 동기화는 아직 끔). 열지 못하면 메모리 저장으로 대신 실행하고 "임시 저장" 안내를 보여 준다.
- `PraiseRecord` 속성 이름·타입 변경은 기존 사용자 데이터에 영향 → 바꾸기 전에 VersionedSchema 마이그레이션 계획을 세운다.
- 개발 환경: **Mac 없음.** Windows·클라우드에서 Claude Code로 코드 작성 → GitHub → iPad Swift Playgrounds에서 실행·App Store Connect 제출 → TestFlight로 iPhone 설치
- 컴파일 검사: `main` push 시 GitHub Actions macOS 서버가 iOS 시뮬레이터용으로 빌드 (`.github/workflows/ios-build.yml`)
- 자동 사용 테스트: `ci/project.yml`(XcodeGen, CI 전용)이 같은 앱 소스 + `ci/UITests` 로 Xcode 프로젝트를 만들어 UI 테스트를 돌린다. **`ThreeCheers.swiftpm` 에 새 최상위 폴더를 만들면 `ci/project.yml` sources 에도 추가한다.** UI 테스트가 찾는 accessibilityIdentifier 를 지우거나 바꾸지 않는다.
- CI 러너는 `macos-26-intel`(작업 150분). 느려서 UI 테스트는 짧은 대기 대신 최소 15초 폴링 도우미(`waitForLabelContaining`·`waitForText`)를 쓰고, 실패한 테스트는 1번 다시 돌린다. 실패하면 screenshots 브랜치 `uitest/failures.txt`·`results.txt`·`*-zz-fail-<테스트>.png` 를 먼저 본다. 문서만 바꾼 push 는 커밋 메시지에 `[skip ci]` 를 넣어 돌고 있는 CI 를 끊지 않는다. 코드가 바뀐 커밋 메시지에는 이 글자를 (설명으로라도) 쓰지 않는다 — 메시지 어디에 있어도 CI 가 건너뛰어진다.
  - UI 테스트 단계의 XcodeGen 은 공식 릴리스(2.49.1) zip 을 먼저 쓰고 실패할 때만 Homebrew(Intel 러너는 소스 빌드라 약 18분).
  - `PraiseFlowUITests` 는 `app.launch()` 대신 `launchApp()`(시뮬레이터가 앱을 못 띄우면 종료 후 1번 재실행), 기록 삭제는 `deleteRow(containing:)`(화면 가운데로 옮긴 뒤 길게 누르기 · 메뉴 15초 · "Timed out while evaluating UI query" 는 허용하고 1번 더 길게 누르기). 기록을 남기는 테스트는 `pendingDeletions` 에 적고 `addTeardownBlock { cleanUpPendingRecords() }` 로 실패해도 치운다. Top 3 개수는 테스트 시작 시점 개수 기준(상대 개수)으로 확인한다. `EnglishLocaleUITests` 도 같은 방식(`launchApp()`·`deleteRow(containing:menuTitle:)`·`cleanUpAddedRecords()`)을 쓴다.
- TestFlight 업로드는 `.github/workflows/testflight.yml` (수동 실행 전용 — Actions → TestFlight upload → Run workflow, 입력 `marketing_version`). `ci/project.yml` 의 `ThreeCheers` 스킴(앱 + 위젯)을 서명 없이(`CODE_SIGNING_ALLOWED=NO`) 아카이브하고, 내보내기에서 App Store Connect API 키(Secrets `ASC_KEY_ID`·`ASC_ISSUER_ID`·`ASC_KEY_P8`)로 자동 서명·업로드한다(`ci/ExportOptions.plist`). 서명 없는 아카이브에는 entitlements 가 남지 않으므로 내보내기 전에 `ci/Generated/*.entitlements` 로 위젯 → 앱 순서로 임시(ad-hoc) 서명해 App Group `group.com.ppudut.app` 을 다시 넣고, 먼저 IPA 로 내보내(destination export) 앱·위젯의 실제 서명 entitlements 와 `embedded.mobileprovision` 에 App Group 이 있는지 확인한 뒤에만 업로드한다(없으면 실패). 빌드 번호 = 실행 번호. PR·push 트리거를 붙이지 않고, 시크릿 값을 로그에 찍지 않는다. `ThreeCheersCI` 스킴(UI 테스트)은 그대로 둔다.
- 화면 확인: 같은 워크플로가 iPhone 시뮬레이터에서 5개 화면(홈·캘린더·칭찬 작성·결산·설정)을 캡처해 `screenshots` 브랜치에 올린다. 화면을 바꾸면 push 후 이 브랜치의 이미지를 직접 확인한다 (`git fetch origin screenshots`).
- 꽃 그림(정원·꽃다발·위젯·카드)은 `DesignSystem/Components/TCFlowerPainter.swift`(Canvas 벡터), 색은 `DesignSystem/TCFlowerPalette.swift` 만 쓴다. 이모지·외부 이미지 금지. 스타일은 앱 아이콘 V1(`docs/뿌듯-AppIcon-1024.png`)과 같은 굵은 선 카툰 캐릭터: 먹갈색 외곽선(`TCFlowerPalette.outlineHex`)·플랫 채움·하이라이트 1개·꽃마다 다른 얼굴(`TCFlowerPainter.face(for:)`). 선 두께는 `lineWidth(radius:)` 로 한 그림 안에서 통일한다. 꽃다발(`TCBouquetView.swift`)은 꽃 아래(줄기 쪽)에서 낮게 감싼 크라프트지(`TCFlowerPalette.kraftHex`·`kraftShadeHex`, 테마와 상관없이 고정, 허리 X 교차 + 사다리꼴 치마 + 줄기 끝단)와 얇은 두 고리 리본(리본 색만 테마)으로 그린다 — 참고 `docs/뿌듯-꽃다발-포장지-참고.png`.
- 앱 아이콘: `Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` (Package.swift `.asset("AppIcon")`, ci/project.yml `ASSETCATALOG_COMPILER_APPICON_NAME`). CI 가 `CFBundleIconName = AppIcon` 을 확인한다.
- App Store 1.0 준비: 개인정보 매니페스트 `ThreeCheers.swiftpm/Resources/PrivacyInfo.xcprivacy`(추적 없음·수집 데이터 없음, UserDefaults 사유 `CA92.1`·`1C8F.1`)는 `ci/project.yml` 이 Resources 폴더째 앱과 위젯에 넣는다. 새 Required Reason API(파일 시각·디스크 용량·부팅 시간 등)를 쓰면 이 파일에 사유를 더한다. `ci/project.yml` 의 앱·위젯은 iPhone 전용(`TARGETED_DEVICE_FAMILY: "1"`) — `UIDeviceFamily = [1]` 과 두 번들의 매니페스트는 ci/project.yml 빌드에서만 확인한다(ios-build.yml UI 테스트 단계의 `dd-ui` 산출물, testflight.yml 아카이브). `Package.swift` 의 `supportedDeviceFamilies` 는 iPad Playgrounds 실행용이라 `[.pad, .phone]` 을 남기고, 그 SwiftPM 빌드(ios-build.yml '빌드 확인' 단계)는 `[1,2]` 가 맞으므로 매니페스트만 확인한다.
- 위젯 확장이 함께 컴파일하는 앱 파일은 `ci/project.yml` 의 PpudutWidget sources 에 하나씩 적혀 있다. 그 파일에 앱 전용 타입(PraiseStore 등)을 쓰지 않는다.
- 그 달의 꽃은 `Models/MonthFlowerSeedStore.swift`(UserDefaults 에 "yyyy-MM" → 꽃 영구 저장)에서 정한다. 이미 저장된 달의 꽃을 바꾸지 않는다. 꽃은 24종(`GardenFlower`), 새 꽃 그림은 `TCFlowerPainterMore.swift`.
- 빠른 뿌듯 칩 목록(기본 8개 + 사용자 칩)은 `Models/QuickChipStore.swift`(App Group UserDefaults)에서만 읽고 바꾼다. 기본 칩 id(water 등)는 바꾸지 않는다.
- 나만의 카테고리(1.2): 기본 6종(`PraiseCategory` — rawValue·이름·아이콘·`TCColor.category` 색은 바꾸지 않는다) 뒤에 사용자 카테고리를 붙인다. 목록은 `Models/CustomCategoryStore.swift`(App Group UserDefaults `ppudut.customCategories.v1`, 이름 8자·중복 금지(기본 6종 포함)·보이는 것 최대 12개·아이콘 24개 `CustomCategory.symbols`·색 8개 `TCColor.categoryTint(0..<8)`)에서만 읽고 바꾼다. **지우지 않고 숨긴다**(`isHidden`) — 기록에는 id(`PraiseEntry.customCategoryID` · `PraiseRecord.customCategoryRawValue`, 1.2 에서 추가한 옵셔널)만 남으므로 숨겨도 예전 기록·결산에 이름·아이콘·색이 그대로 나온다. 한 기록은 `category`(기본)와 `customCategoryID` 중 하나만 갖는다(둘 다 nil = 미분류, 못 찾은 id 도 미분류). 화면 표시는 `PraiseCategoryItem`(앱 전용 — `PraiseEntry.swift`·`PraiseCategory.swift` 는 위젯도 컴파일하므로 거기에 `CustomCategoryStore` 를 쓰지 않는다). 기록 작성 칩 줄은 `Features/Compose/CategoryPickerRow.swift`(식별자 `editor|voice.category.<rawValue>` 그대로, 나만의 `…category.custom.<id>`, 새로 만들기 `…category.add`). 결산 `summary.category` 접근성 라벨 형식 `"이름 N개, P퍼센트"` 는 바꾸지 않는다.
- 앱 잠금(1.2): `Services/Lock/AppLockManager.swift`(기기 UserDefaults `ppudut.appLock.enabled`, 기본 꺼짐, `.deviceOwnerAuthentication`). 켜기는 확인 성공 뒤에만. `.background` 에서 잠그고(`.inactive` 는 잠그지 않음) `.active` 에서 한 번 자동으로 묻고, 취소하면 잠금 화면 버튼(`lock.unlockButton`)으로만 연다. 잠금 화면은 `Features/Lock/LockWindowPresenter.swift` 가 맨 위 창(UIWindow)에 띄워 열린 시트까지 덮고, 탭 화면은 `accessibilityHidden`. 잠겨 있을 때 받은 위젯 '바로 쓰기'는 `AppRouter` 가 보관했다가 연 뒤에 작성 시트를 연다. Face ID 문구 `NSFaceIDUsageDescription` 은 `ci/project.yml` + `InfoPlist.xcstrings`(Package.swift 에는 대응 capability 가 없어 그대로). 캡처·UI 테스트는 DEBUG `-appLockPreview YES`(잠금 화면만 띄우고 설정 값은 안 바꿈). 실제 Face ID 동작은 실기기에서만 확인할 수 있다.
- 하단 탭은 4개(`App/AppTab.swift`: 홈 · 캘린더 · 결산 · 설정). 따로 있던 '기록하기' 탭은 홈과 겹쳐 없앴다 — 글·음성 기록은 홈의 `RecordActionSection`·3칸에서 열고, 작성 도움 카드 '뿌듯함이 잘 안 떠오를 땐'(`Features/Home/PraisePromptHintCard.swift`)은 홈의 기록 버튼 바로 아래에 있다. 위젯 '바로 쓰기'(`ppudut://write`)는 홈 탭으로 열고 `AppRouter.requestComposer()` → `HomeView` 가 글 작성 시트를 띄운다. 캡처용 `-openComposer YES` 도 홈에서 시트를 연다.
- 앱 정체성: **하루 세 번, 나를 칭찬하는 앱.** 홈 맨 위 '오늘의 뿌듯 3칸'(`Features/Home/TodayCountCard.swift`, `home.todaySlots`) + 3칸을 채우면 축하 카드(`ThreeCheersCelebrationCard`, 하루 한 번 `@AppStorage("lastThreeCheersCelebratedDay")`). 칸 수·`N/3`·축하 문구·꽃 단계 범례는 `Models/DailyCheerGoal.swift` 에서만 정한다(위젯도 컴파일). 4개 이상 기록을 막지 않는다. `home.todayCount` 라벨은 "오늘의 뿌듯 N개"(오늘 전체 개수) 그대로 둔다 — UI 테스트가 숫자를 읽는다.
- 기록 수정: 홈·캘린더의 `PraiseRow` 를 길게 누르면 `praiseRowMenu`(`Features/Home/PraiseRow.swift`) 메뉴 '수정'·'삭제'가 나온다(UI 테스트가 버튼 이름으로 찾는다). 수정은 `PraiseEditorSheet(editing:)` → `PraiseStore.update(_:content:category:customCategoryID:)` 로 내용·카테고리(기본 또는 나만의)만 바꾸고 `source`·`createdAt`·`transcript` 는 그대로 둔다(글·음성·빠른 기록 모두).
- 위젯은 4종(오늘의 뿌듯·빠른 뿌듯·이달의 정원·잠금 화면). 실기기 진단: 설정 > 홈 화면 위젯 맨 아래 작은 글(`widget.diagnostics`: `lastResult`·App Group 폴더 OK/nil·앱 언어·저장된 요약의 오늘 개수). 위젯 확장은 SwiftData 를 열지 않고, App Group 의 요약 JSON·빠른 칩 받은 편지함만 쓴다.
- DEBUG 꽃 그림 모음 `-renderFlowerGallery YES` 와 카드 그림은 UI 테스트가 `PPUDUT_EXPORT_DIR` 로 PNG 를 남겨 screenshots 브랜치 `uitest/g*.png`·`zz-*.png` 로 올라간다.
- 영어 화면: CI 캡처는 `en-*.png`(`-AppleLanguages "(en)" -AppleLocale en_US`), UI 테스트 `EnglishLocaleUITests`(영어 시스템 → 앱 안에서 한국어 → 시스템 따라가기). DEBUG 실행 인자 `-appLanguage system|ko|en`.
- 현재 iPad Swift Playgrounds 는 "Prewarm failed" 버그로 실행 불가 (iPadOS 27.2.1). 캡처용 실행 인자는 `App/LaunchOptions.swift` (DEBUG 전용).

## 절대 규칙
1. **실제 근거 없이 "빌드 성공", "동작 확인" 같은 표현을 쓰지 않는다.** 컴파일은 GitHub Actions 결과, 동작은 iPad/iPhone에서 사용자가 확인한 결과만 근거로 인정한다.
   검증 결과는 `docs/VERIFICATION.md`의 표에 근거와 함께 기록한다.
2. **가짜 사용자 기록을 실제 데이터처럼 화면에 넣지 않는다.** 데이터가 없으면 빈 상태 화면을 보여 준다.
   `#Preview` 에서 예시 데이터가 필요하면 `PreviewSamples` 처럼 이름으로 예시임을 드러내고, 앱 실행 경로에서는 절대 쓰지 않는다.
3. 아직 구현되지 않은 기능은 `FeatureFlags` 로 끄고, **출시 화면에는 보이지 않게 숨긴다** (App Store 심사 2.1 미완성 기능 대비 — 2026-12-24 설정의 'iCloud 동기화 준비 중'·중복 '음성 기록' 행 제거). "준비 중" 배지(`TCComingSoonBadge`)를 새 화면에 쓰지 않는다.
4. 비밀 값(API 키 등)은 커밋하지 않는다. `.gitignore` 를 지킨다.

## 구조
```
ThreeCheers.swiftpm/  Swift Playgrounds 앱 패키지 (iPad Playgrounds·Mac Xcode 둘 다 이 폴더를 연다)
  Package.swift   앱 이름·번들 ID·아이콘·권한 (Playgrounds 앱 설정이 다시 쓸 수 있음)
  App/            앱 진입점, 탭 구성
  DesignSystem/   색상·폰트·간격 토큰 + 공통 컴포넌트 (접두사 TC)
  Models/         PraiseEntry 등 순수 데이터 모델
  Data/           PraiseRepository 프로토콜, 구현체, PraiseStore(@Observable), PersistenceController
    SwiftData/    PraiseRecord(@Model), SwiftDataPraiseRepository — 기본 저장소
  Features/       화면별 폴더 (Home, Calendar, Compose(글 작성·음성 기록 시트), Summary, Settings, Share(카드 저장·공유), Widget(위젯 화면·미리보기))
  Services/       음성 받아쓰기(Speech/SpeechTranscriber.swift), 기록 알림(Notifications), iCloud 동기화 프로토콜(추후)
ThreeCheersWidget/  WidgetKit 확장 PpudutWidget 코드 (ci/project.yml 에서만 빌드. Playgrounds 불가 → 실기기는 Mac 필요)
WebPreview/         브라우저용 디자인 미리보기 (실제 SwiftUI 아님)
docs/               검증 체크리스트 등 문서
.github/workflows/  GitHub Actions 빌드 검사
```

## 코딩 규칙
- 화면은 기능별 작은 컴포넌트로 나눈다. 한 파일에 한 주요 View.
- 색상·폰트·간격은 반드시 `TCColor`, `TCFont`, `TCSpacing`, `TCRadius` 토큰을 사용한다. 하드코딩 금지.
- View는 저장소 구현을 직접 알지 않는다. `@Environment(PraiseStore.self)` 만 사용한다.
- 저장 방식 교체(메모리 → SwiftData)는 `PraiseRepository` 구현체만 바꿔서 해결한다.
- 사용자에게 보이는 문구의 원문은 한국어, 해요체. 영어 번역은 `ThreeCheers.swiftpm/Resources/Localizable.xcstrings`(sourceLanguage ko, ko·en, 앱·위젯 공통). 앱 이름·권한 문구는 `InfoPlist.xcstrings`(영어 이름 ThreeCheers).
  - `Text("…")`·`Button("…")` 같은 SwiftUI 글자는 그대로 쓰면 카탈로그 키가 된다. 코드에서 만드는 `String` 은 `String(localized: "…", bundle: .l10n, locale: L10n.locale)` 로 쓴다 (`Bundle.l10n` = 앱 언어 번들, `Models/AppLanguage.swift`). `locale` 을 빼면 영어 복수형(one/other)을 아이폰 언어 규칙으로 골라 한국어 아이폰 + 앱 English 에서 "1 days" 가 된다.
  - 새 글자를 넣으면 카탈로그에 영어 번역을 함께 넣는다. CI(`ci/l10n_check.py`)가 컴파일러가 뽑은 키(.stringsdata)마다 영어 번역이 있는지 검사해 빠지면 실패한다. 영어 복수형은 xcstrings `substitutions`(plural one/other).
  - 한국어 조사(을/를, 이/가)는 키를 둘로 나눈다. 뜻이 겹치는 짧은 글자는 `String(localized: "unit.count", defaultValue: "개", …)` 처럼 영문 키 + defaultValue.
  - 앱 언어(설정 > 언어 / Language: 시스템 따라가기·한국어·English)는 App Group UserDefaults `ppudut.appLanguage` 에 저장하고 위젯도 같은 값을 읽는다. 앱 화면은 `App/AppLanguageSettings.swift`(@Observable) 로 바뀐 것을 알고 다시 그린다. `L10n`·`Bundle.l10n` 은 글자마다 불리므로 UserDefaults·로캘을 새로 만들지 않는다(캐시). AppleLanguages 는 바꾸지 않는다. 이미 저장한 기록 내용은 번역하지 않는다 (기본 빠른 칩은 처음 문구 그대로면 현재 언어로 보여 준다).
- 날짜·월·요일 표시는 앱 언어 로캘 `L10n.locale`(`TCDateFormat`, `Calendar.praise`). 월 이름은 `TCDateFormat.monthName(_:)`·`shortMonthName(_:)` 을 쓰고 `"\(n)월"` 을 직접 만들지 않는다.
  - 요일 이름은 `TCDateFormat.shortWeekdaySymbols`·`weekdayHeaders(firstWeekday:)`·`shortWeekday(of:)` 만 쓴다. `PraiseStore.calendar` 는 앱을 켤 때 만들어져 앱 안에서 언어를 바꿔도 로캘이 그대로이므로 그 달력의 `…WeekdaySymbols` 나 차트 `format: .dateTime.weekday` 로 글자를 만들지 않는다.
  - 화면 글자를 `static let` 에 담지 않는다 (처음 읽은 언어로 굳는다). `static var` 로 그릴 때마다 찾는다.
- 기록 내용은 `PraiseEntry.displayContent` 로 보여 준다: 기본 빠른 칩 8종으로 남긴 빠른 기록(`source == .quick`)은 저장된 언어와 상관없이 지금 앱 언어 문구로, 직접 쓴 글은 원문 그대로(번역 금지). `PraiseRanking` 은 기본 칩을 `chip:<id>` 로 합쳐 센다. 위젯 요약은 `todayChipIDs`·`languageCode` 를 함께 남기고 위젯은 `todayLines` 로 그린다.
- 음성 받아쓰기 로캘은 앱 언어를 따른다 (`L10n.speechLocaleIdentifier`: ko-KR · en-US).

## 디자인 방향
- 따뜻한 크림색 배경, 라벤더·피치 포인트 컬러
- 미니멀, 둥근 모서리 카드, 감성적인 둥근 고딕 제목 (나눔스퀘어라운드 ExtraBold / Bold — `ThreeCheers.swiftpm/Resources`, OFL 라이선스 `docs/fonts/NanumSquareRound-OFL.txt`)
- iPhone 세로 화면 기준, 현재는 라이트 모드 고정 (다크 모드는 토큰만 분리해 둠)

## Swift Playgrounds 호환 규칙
- 모든 Swift 파일은 `ThreeCheers.swiftpm/` 아래에 둔다. 외부 패키지 의존성은 꼭 필요할 때만 추가한다.
- 앱 확장(위젯 등)이 필요한 기능은 Playgrounds에서 만들 수 없다. 추가 전에 사용자에게 Mac 필요 여부를 알린다.
- 권한(마이크 등)은 Playgrounds 앱 설정 > 기능에서 추가하도록 안내한다.

## 검증 구분
- Windows/클라우드: 파일 구조, 코드 리뷰, 웹 미리보기
- GitHub Actions (macOS): 컴파일 (시뮬레이터용, 서명 없음)
- iPad Swift Playgrounds: 화면 실행, SwiftData, 마이크·음성 인식
- iPhone (TestFlight): 실제 사용, 음성 기록 실기기 확인
- Mac 필요 (클라우드 Mac 대여 가능): WidgetKit, CloudKit 동기화
