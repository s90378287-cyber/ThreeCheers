# 검증 체크리스트

> 규칙: 근거 없이 "완료"로 표시하지 않는다.
> 상태 표기: ⬜ 미확인 · ✅ 확인됨(날짜·환경·근거 기록) · ❌ 문제 있음(이슈 기록)

## 현재 상태 요약 (2026-12-17)
- 개발 환경: Mac 없음. Windows·클라우드(Claude Code) → GitHub → iPad Swift Playgrounds → TestFlight → iPhone
- CI 러너: 저장소를 공개로 바꾸고 `runs-on: macos-26-intel`(작업 150분, UI 테스트 110분, 실패한 테스트 1번 다시 시도)로 옮김. Intel 러너는 느려서 UI 테스트만 30~45분 걸림
- 마지막 CI: 커밋 e0545c1, 실행 50044270223 (push) — **빌드 성공, 자체 점검 `SELFTEST PASS`, UI 테스트 9개 모두 첫 시도에 통과 (`** TEST SUCCEEDED **`)**, screenshots 브랜치 갱신. 바로 앞 수동 실행 50031682692(eaaf954)도 9개 모두 통과 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50044270223
- 알려진 CI 현상: 자체 점검 첫 실행의 출력이 1초쯤 뒤 중간에 끊기는 일이 잦다(이번에도 flowerSeed 뒤). 충돌 보고서는 시스템 프로세스(Spotlight 등)뿐이고, 워크플로가 한 번 더 돌리면 통과한다
- 실패하면 screenshots 브랜치 `uitest/failures.txt`(실패 줄·이유)·`uitest/results.txt`·`*-zz-fail-<테스트>.png` 로 원인을 남긴다
- 실행 확인(실기기): 없음

## 1. Windows / 클라우드
| 항목 | 상태 | 비고 |
|---|---|---|
| 폴더 구조가 CLAUDE.md 와 일치 | ⬜ | |
| 가짜 사용자 기록이 앱 실행 경로에 없음 | ⬜ | `#Preview` 도 빈 저장소만 사용 |
| 미구현 기능이 FeatureFlags + "준비 중" 배지로 표시 | ⬜ | |
| 웹 미리보기(WebPreview/index.html)로 디자인 확인 | ✅ | 2026-12-16 헤드리스 브라우저에서 5개 탭·칭찬 저장 동작 확인 (실제 SwiftUI 아님) |
| 웹 미리보기 제목을 둥근 고딕으로 맞춤 | ⬜ | 2026-12-16 `WebPreview/index.html` 에 나눔스퀘어라운드 webfont(CDN) 적용. 브라우저에서 다시 열어 확인 필요 |

## 2. GitHub Actions (macOS 서버 컴파일)
| 항목 | 상태 | 비고 |
|---|---|---|
| `ThreeCheers.swiftpm` 시뮬레이터용 빌드 (서명 없음) | ✅ | 2026-12-16, Xcode 16.4 / macOS 15 러너, 커밋 71643f7. BUILD SUCCEEDED, 칭찬셋.app 생성, 코드 경고 없음. https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49761016768 |
| iPhone 시뮬레이터 실행 (15초 후 충돌 없음) | ✅ | 2026-12-16, 커밋 7b57377. 실행 프로세스 확인, 충돌 보고서 없음. 화면 확인은 아님. https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49762915940 |
| 6개 화면 시뮬레이터 캡처 (빈 상태) | ✅ | 2026-12-16, iPhone 17 Pro / iOS 26.2 시뮬레이터, 커밋 db8f714. 홈·캘린더·기록하기·작성 시트·결산·설정 모두 표시, 충돌 없음. https://github.com/s90378287-cyber/ThreeCheers/tree/screenshots |
| SwiftData 저장 자체 점검 (저장 → 다시 열기 → 읽기 → 수정 → 삭제) | ✅ | 2026-12-16, iOS 26.2 시뮬레이터, 커밋 f9c77b4. `SELFTEST PASS`. 점검용 임시 저장 파일 사용 (실제 기록 아님). 매 push 마다 자동 실행 |
| 제목 둥근 고딕(나눔스퀘어라운드) 반영 | ✅ | 2026-12-16, 커밋 a16f996. `** BUILD SUCCEEDED **`(Swift 84개 컴파일), 앱 번들에 `NanumSquareRoundEB.ttf`·`NanumSquareRoundB.ttf` 포함. 실행 로그 `[font] files found: 2` / `NanumSquareRoundEB registered` / `NanumSquareRoundB registered`. 홈 제목 "오늘의 나를 칭찬해"가 둥근 고딕 ExtraBold 로 렌더링(제목 잉크 폭 780px, 이전 741px / 글자 끝이 둥근 형태). https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49773441615 |
| 앱 이름 칭찬노트 | ✅ | 2026-12-16, 같은 실행. `칭찬노트.app` 생성, 설정 화면 '앱 이름 칭찬노트' 표시 |
| 앱 이름 **뿌듯** · 새 문구 반영 | ✅ | 2026-12-16, 커밋 0b86461. `** BUILD SUCCEEDED **`, `뿌듯.app` 생성, 홈 제목 "오늘의 뿌듯"과 카드·빈 상태 문구가 나눔스퀘어라운드로 렌더링, 설정 화면 '앱 이름 뿌듯', UI 테스트 통과(45.6초). https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49775744591 |
| 6개 화면 캡처 + 자동 사용 테스트 | ✅ | 2026-12-16, 같은 실행. `testWriteRelaunchViewAndDeletePraise` 통과(45.5초). 스크린샷: https://github.com/s90378287-cyber/ThreeCheers/tree/screenshots |
| 결산 집계 계산 (주간·연간: 개수·기록한 날·최장 연속·달별·카테고리·요일·시간대) | ✅ | 2026-12-16, 커밋 e162ccb, iOS 26.2 시뮬레이터. `SELFTEST stats ok` (기간 경계·동점 처리 포함 17개 항목. 메모리 안의 점검용 기록, 화면에 안 나옴) https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49780797357 |
| "그때의 뿌듯" 규칙 (30개 미만 숨김, 오늘 기록 제외, 지우면 다시 고름) | ✅ | 2026-12-16, 같은 실행. `SELFTEST pastPraise ok` |
| 결산 그래프 화면 (주간·월간·연간, 한 해의 뿌듯 지도, 카테고리 도넛, 패턴) | ✅ | 2026-12-16, 같은 실행. 자동 사용 테스트 통과(62.0초), 캡처 07~11번에서 막대·도넛·지도·하이라이트 표시 확인 (테스트용 기록 1개라 막대 1개). 기록이 많을 때의 모습은 아직 미확인 |
| 홈 "그때의 뿌듯" 카드 | ✅ | 2026-12-16, 같은 실행. 조건을 낮춘 실행(1개 이상·오늘 포함)에서 카드 표시(캡처 05번), 기본 조건(30개)에서는 카드가 안 나오는 것 확인 |
| 밝은 바탕 + 5색 테마(라일락·연핑크·연블루·연두·레몬) · 설정 테마 선택 | ✅ | 2026-12-16, 커밋 e1391c6. `** BUILD SUCCEEDED **`(Swift 110개 컴파일), iPhone 17 Pro / iOS 26.2 시뮬레이터. 홈은 밝은 `#FCFBFE` 바탕에 라일락 카드, 음성 기록 카드에 테마 색 1.5pt 테두리 표시. 설정에 테마 색상 선택(라일락 기본 체크). UI 테스트 `testSwitchThemePersistsAndRestoresLilac` 통과(51.4초: 다섯 테마를 차례로 눌러 각 홈 화면 캡처 02·04·05·06·07, 연핑크 재시작 후 유지, 라일락 복원), `testWriteRelaunchViewAndDeletePraise` 통과(61.3초). 다섯 테마 홈 캡처에서 음성 기록 카드 테두리 확인. https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49783341256 |
| 밀키 파스텔 팔레트 대비 검토 (연핑크 `#FDF0F3`·연두 `#EEF6F0`·연블루 `#ECF4FC`·레몬 `#FFF9E6`) | ✅ | 카드·장식은 요청한 밀키 색을 그대로 쓰고, 작은 글자·주요 버튼은 같은 색 계열의 진한 포인트(연핑크 `#A4526F`, 연두 `#407859`, 연블루 `#3A6CB8`, 레몬 `#8F6800`)로 대비 4.5:1 이상 확보(계산 확인). 화면 캡처로 렌더링 확인 |
| 빠른 뿌듯 칩 (홈·기록하기) | ✅ | 2026-12-16, 커밋 1615c25, iPhone 17 Pro / iOS 26.2 시뮬레이터. 칩을 누르면 오늘 개수 1→2→3 증가, `+1` 표시·칩 강조·진동, 기록이 `빠른 기록` 출처와 칩 카테고리로 저장. 자체 점검 `SELFTEST quickChip ok`(한 번=1개, 두 번=2개). UI 테스트 통과(80.2초). 캡처: `downloads/ppudut-v2-home.png`, `ppudut-v2-home-empty.png` https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49793672886 |
| 캘린더 배지 (1개·2개·3개+ 크기/색 변화) | ✅ | 같은 실행. UI 테스트가 칩 1·2·3개일 때 캘린더를 차례로 캡처: 1개 작은 점, 2개 큰 점, 3개 반짝이 배지, 날짜 칸 읽기 문구에 `3개` 포함. 달력 아래 "이번 달 1일 기록 · 뿌듯 3개" 요약. 단계 계산은 `SELFTEST calendarBadge ok`. 캡처: `downloads/ppudut-v2-calendar.png`·`-calendar-1.png`·`-calendar-2.png` |
| 결산 '가장 많이 한 뿌듯 Top 3' (주간·월간·연간) | ✅ | 같은 실행. 주간 화면과 연간(올해) 화면 모두에서 랭킹 카드 표시, 1위 `물 한 잔 마심 2개`·2위 `제때 쉼 1개` 확인. 같은 문구 묶기·공백 정리·개수/최근 순 정렬·빈 내용 제외는 `SELFTEST ranking ok`. 캡처: `downloads/ppudut-v2-summary-week.png`·`ppudut-v2-summary.png` |
| 기록 알림 (매일 밤 9시 30분 로컬 알림) | ✅ 구현 · ⬜ 실제 알림 수신은 미확인 | 같은 실행에서 설정의 스위치를 켜면 `알림 시간 오후 9:30` 선택이 나타나고, 다시 끄면 사라지는 것을 UI 테스트로 확인. 알림 트리거가 21:30에 반복되는지는 `SELFTEST reminder ok`(계산). 시스템 권한 대화상자에서 '허용'을 눌러 켜지는 동작은 2026-12-16 실행 49790475411 캡처에서 확인(그 뒤 자동 테스트는 실행 인자로 권한을 줘 대화상자 없이 확인). **실제 기기에서 그 시각에 알림이 오는지는 아직 확인 안 됨** 캡처: `downloads/ppudut-v2-settings.png` |
| 기록 알림 켜기·끄기·시간 바꾸기 (끄면 `ppudut.reminder.daily` 취소, 켜면 권한 확인 후 예약, 시간 바꾸면 바로 다시 예약, 다시 켜도 유지) | ✅ 시뮬레이터 · ⬜ 실제 알림 수신 | 2026-12-17, 커밋 0d8699d, iOS 26 시뮬레이터. `SELFTEST reminder ok`(가짜 예약기로 끄기 취소·시간 변경 재예약·다시 열기 유지). `testReminderTimeChangeRelaunchAndOff` 통과(552.1초): 시스템 권한 창에서 '허용' → '매일 오후 9:30에 알림이 예약되어 있어요' → 휠로 오전 8:00 → '매일 오전 8:00에…' → 앱 다시 켜도 켜짐·오전 8:00 → 끄면 '예약된 알림이 없어요' → 다시 켜도 꺼짐, 시간 오전 8:00 저장. 상태 줄은 설정 값이 아니라 **알림 센터에 실제로 예약된 요청**을 읽은 값. 캡처 `uitest/01~05-reminder-*.png`. 그 시각에 실제로 알림이 오는지는 iPhone 에서 확인 필요 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50014048152 |
| 자동화 워크플로 파일 수정 | ✅ | 2026-12-17 부터 push 가능(커밋 d7810b1·e8d896f·08f7038·2cfd1ef 에서 러너·시간 한도·실패 기록·다시 시도 변경). 예전에는 `workflows` 권한이 없어 거부됐음 |
| 한 달 뿌듯 정원 — 꽃 결정·칸 계산 (12달 모두 다른 꽃, 같은 달 같은 꽃, 해마다 다른 1월, 35칸/28칸, 다른 달 기록 제외) | ✅ | 2026-12-16, 커밋 4a255f2, iOS 26.2 시뮬레이터. `SELFTEST garden ok` https://github.com/s90378287-cyber/ThreeCheers/actions/runs/49813577866 |
| 한 달 뿌듯 정원 — 화면 (결산 맨 위, 오늘 칸 꽃, 지난달로 넘기면 꽃 바뀜, 다시 켜도 같은 꽃, 연핑크 테마) | ✅ | 같은 실행. `testQuickChipsCalendarBadgesSummaryRankingAndReminder` 통과(129.7초), 캡처 `uitest/07-summary-garden.png`·`08-summary-garden-prev-month.png`·`09-summary-garden-pink.png` |
| 수채화 꽃 12종 · 분기/연간 꽃다발 · 선물 카드(1080×1350) | ✅ | 같은 실행. `SELFTEST bouquet ok`, `testFlowerGalleryRendersAllThemes` 통과(18.6초), 캡처 `uitest/g1-*`·`g2-*`·`11-summary-bouquet-quarter.png`·`12-bouquet-gift-sheet.png`·`13-summary-bouquet-year.png` |
| 음성 받아쓰기 → 음성 기록 저장 | ✅ 시뮬레이터 · ⬜ 실제 마이크 | 같은 실행. `SELFTEST voice ok`, `testVoiceDictationSavesVoicePraise` 통과(37.5초). **실제 마이크가 아니라 DEBUG 실행 인자 `-voiceScript` 로 받아쓴 문장을 흉내 낸 것** 캡처 `uitest/01-voice-sheet-listening.png`·`02-voice-sheet-done.png`·`04-voice-permission-denied.png`. 2026-12-17 실행 50031682692 에서도 `testVoiceDictationSavesVoicePraise` 통과(123.1초, 받아쓴 글 대기를 15초 폴링으로 바꾼 뒤) https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50031682692 |
| 올해의 뿌듯 카드 (연간 공유 카드) | ✅ | 같은 실행. 캡처 `uitest/14-year-card-sheet.png` |
| 위젯 종류 (오늘의 뿌듯 S/M · 빠른 뿌듯 M · 이달의 정원 S/M · 잠금 화면 원형/사각) + 편집 옵션(테마·칩 3개·누르면 열 화면) | ✅ 컴파일·미리보기 · ⬜ 실제 홈 화면 | 같은 실행. 위젯 확장 `PpudutWidget`(WidgetBundle 4종)이 UI 테스트 앱과 함께 빌드되어 `** TEST SUCCEEDED **`. `SELFTEST widget ok`·`widgetOptions ok`(옵션 기본값·칩 대체·App Group 받은 편지함 왕복(임시 폴더)·예전 스냅숏 JSON 읽기). `testWidgetPreviewAndDeepLinks` 통과(20.7초): 설정 미리보기 7종·편집 안내 문구, `ppudut://garden`·`write`·`home` 열기. 캡처 `uitest/01-settings-widget-preview.png`·`03-settings-widget-preview-lock.png`·`04-deeplink-garden.png` |
| 위젯 '빠른 뿌듯' 칩을 눌러 앱을 열지 않고 저장 (QuickPraiseIntent) | ⬜ | 저장 흐름(받은 편지함 → 앱을 열 때 가져오기)은 임시 폴더 자체 점검으로만 확인. 서명 없는 CI 빌드는 App Group 이 없어 **실제 홈 화면 버튼 동작은 미확인** (Mac + 실기기 필요) |
| `ppudut://garden` 이 결산 '월간' 정원으로 열림 | ✅ | 4a255f2 에서는 '주간'으로 열렸음 → 8f2181e 에서 `AppRouter` 로 고침. 2026-12-17 실행 50000919755 `testWidgetPreviewAndDeepLinks` 통과(111.3초, '월간' 선택 확인 포함), 캡처 `uitest/04-deeplink-garden.png` https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50000919755 |
| 풍성한 꽃다발 (봉오리 0.55·중간 0.8·큰 꽃 1.0~1.15, 기록 수별 줄기 수, 초록 풀·유칼립투스·고사리, 앞뒤 포장지) | ✅ | 2026-12-17 실행 50000919755. `SELFTEST bouquet ok`, `testFlowerGalleryRendersAllThemes` 통과(181.0초). 캡처 `uitest/g10-bouquet-richness-*.png` 에서 분기·연간 4/17/50/100개일 때 줄기 5/11/20/28개로 늘어나는 것 확인 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50000919755 |
| 꽃 24종 (프리지아·물망초·은방울꽃·목련·안개꽃·개나리·아네모네·작약·연꽃·나팔꽃·매화·유채꽃 추가) | ✅ | 6461a0f 의 `SELFTEST FAIL garden`(오래된 12색 검사)은 8f2181e 에서 고침. 2026-12-17 실행 50000919755 `SELFTEST garden ok`·`flowerSeed ok`, 캡처 `uitest/g1-flowers-*.png` 에 24종 × 0·1·2·3·5개 표시 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50000919755 |
| 달마다 랜덤 꽃씨 (`MonthFlowerSeedStore`: 첫 진입 때 뽑아 영구 저장, 최근 12달 꽃 제외, 24종 다 쓰면 초기화) · 홈 '꽃씨 도착' 카드 | ✅ | 2026-12-17 실행 50000919755. `SELFTEST flowerSeed ok`(같은 달 유지·최근 12달 중복 방지·48달 뽑기), `testAFlowerSeedArrivesOnceAndStays` 통과(75.2초). 캡처 `uitest/01-home-seed-arrival.png`('12월의 꽃씨' 카드)·`02-summary-garden-seed.png` https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50000919755 |
| 나만의 빠른 뿌듯 칩 (홈·기록하기 `+ 추가` 점선 칩, 길게 눌러 수정·숨기기·삭제, 설정 > 빠른 뿌듯 칩 관리·기본 칩 복원, 15자·중복 방지, 최소 1개 유지, 위젯 편집에서 고르기) | ✅ 시뮬레이터 · ⬜ 실제 홈 화면 위젯 | 2026-12-17, 커밋 2cfd1ef, iOS 26 시뮬레이터(macos-26-intel). `SELFTEST customChip ok`(만들기·검사·다시 열기·1탭 기록·Top 3·숨기기/삭제·복원·위젯 칩 고르기·우편함). `testCustomQuickChipAddTapRelaunchRankAndDelete` 통과(512.5초): 추가 → 중복 안내 → 3번 눌러 3개 → 앱 다시 켜도 칩 유지 → 결산 Top 3 1위 '3개' → 관리 목록 '내 칩' → 기본 칩 숨기기/다시 보이기 → 길게 눌러 삭제. 캡처 `uitest/01~11-custom-chip-*.png`. 이 테스트로 **관리 목록 줄의 빈 곳을 누르면 수정 창이 안 열리던 버그**를 찾아 2cfd1ef 에서 고침. 실제 홈 화면 위젯에서 내 칩 고르기·누르기는 Mac + 실기기 필요 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50000919755 |
| 꽃 캐릭터 리디자인 (아이콘 V1 굵은 선 카툰: 먹갈색 외곽선 `#3A2C25`·플랫 채움·24종 얼굴 모두 다름, 0개 새싹 / 1개 봉오리 점 눈 / 2개 반쯤 핀 얼굴 / 3개+ 활짝 + 반짝이, 꽃다발 포장지·리본도 같은 선) | ✅ | 2026-12-18 PR #2, 커밋 79bda3a, 실행 50403780216. `** BUILD SUCCEEDED **`(Swift 186개), `SELFTEST garden ok`(외곽선 색 통일·얼굴 24종·선 두께 검사 추가)·`bouquet ok`·`widget ok`·`SELFTEST PASS`, UI 테스트 10개 모두 첫 시도 통과(`testFlowerGalleryRendersAllThemes` 61.5초). 캡처 `screenshots-pr` 브랜치 `uitest/g1-flowers-*`·`g2-heads-*`·`g3-garden-*`·`g4-bouquet-quarter-*`·`g11-widgets-*` 에서 시뮬레이터 렌더링 확인 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50403780216 |
| 앱 아이콘 V1 (`Resources/Assets.xcassets/AppIcon.appiconset`, `appIcon: .asset("AppIcon")`, `ASSETCATALOG_COMPILER_APPICON_NAME`) | ✅ | 같은 실행. 두 빌드 모두 `.app/Info.plist` 의 `CFBundleIcons > CFBundlePrimaryIcon > CFBundleIconName = AppIcon`, 앱 번들에 `AppIcon60x60@2x.png`·`Assets.car`. iOS 는 맨 위 `CFBundleIconName` 이 아니라 이 위치에 넣어서 CI 검사도 이 위치를 읽는다. swiftpm 빌드에 "Skipping duplicate build file … Assets.xcassets" 경고 1줄(빌드에는 영향 없음). 홈 화면 아이콘 모습은 실기기에서 확인 필요 |
| 홈 부제 두 줄 (`작은 일도 좋아요,` 다음 줄바꿈, 둘째 줄 최소 0.85배) + 알림 시간 휠 재시도 UI 테스트 | ✅ | 2026-12-19 PR #3 병합본 main 41e0d40, 실행 50430052714. `** BUILD SUCCEEDED **`·`SELFTEST PASS`·`** TEST SUCCEEDED **`(`testReminderTimeChangeRelaunchAndOff` 통과). 캡처 `screenshots` 브랜치 `1-home.png` 에서 부제가 두 줄, 둘째 줄이 한 줄에 들어간 것 확인. (PR 실행 50411523113 의 실패는 UTC 자정을 넘긴 기록 개수 차이와 분 휠이 01에 멈춘 것 — 앱 코드와 무관) https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50430052714 |
| 꽃다발 낮은 크라프트지 포장지 (`#E3C29B`/`#CEAA80` 테마 무관 고정, 꽃 아래 윗선 · 허리 X 교차 · 사다리꼴 치마 · 줄기 끝단) + 얇은 두 고리 리본 (테마 색) | ✅ | 2026-12-19 PR #4, 커밋 d39cccf, 실행 50431034771. `** BUILD SUCCEEDED **`, `SELFTEST garden ok`(포장지 색 고정·리본 테마별 검사 추가)·`bouquet ok`·`SELFTEST PASS`, UI 테스트 10개 모두 첫 시도 통과. 캡처 `screenshots-pr` 브랜치 `uitest/g4-bouquet-quarter-*`·`g5-bouquet-year-*`·`g6-bouquet-empty-*`·`g7-bouquet-card-*`·`g8-year-card-*`·`zz-share-bouquet-quarter-lilac.png` 에서 라일락·연핑크·연두 모두 같은 포장지, 리본 색만 다른 것 확인 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50431034771 |
| 기록하기 탭 제거 → 하단 탭 4개(홈·캘린더·결산·설정), '뿌듯함이 잘 안 떠오를 땐' 카드를 홈 기록 버튼 아래로 이동, 위젯 `ppudut://write` → 홈 + 글 작성 시트 | ✅ | 2026-12-21 PR #7(3c4d48c, 실행 50785465753) + 후속 PR #8(37f08d3, 실행 50803176704). PR #8 실행: `** BUILD SUCCEEDED **`·`SELFTEST PASS`(`four tabs`·`deep link write`·`tap tabs` 포함)·`** TEST SUCCEEDED **`(UI 테스트 10개 첫 시도 통과). 캡처 `screenshots-pr`: `1-home.png` 하단 탭 4개, `3-compose-editor.png`(`-openComposer YES`, 앱을 막 켠 상태) 홈 위 글 작성 시트, `uitest/05-home-prompt-hint.png` 카드 제목·질문 3개가 텍스트·음성 기록 버튼 바로 아래·'오늘 남긴 뿌듯' 위, `uitest/05-deeplink-write.png`(PR #7 실행) 켜져 있는 앱에서 `ppudut://write` → 글 작성 시트. PR #7 첫 실행에서는 앱을 막 켤 때 시트가 무시됐고 PR #8 에서 고침. 꺼진 앱을 실제 위젯으로 여는 것은 Mac·실기기에서 확인 필요 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50803176704 |
| UI 테스트 빠른 칩 찾기 보강 (`tapTab` 선택 확인·한 번 더 누르기, `tapChip` 홈 탭 확인·천천히 올리기 최대 8번·실패 시 화면 트리 저장) | ✅ | 2026-12-22 PR #9, 커밋 e8e14b1, 실행 50922287913 2회차(1회차는 결제 문제로 시작 안 됨): `** BUILD SUCCEEDED **`·`SELFTEST PASS`·`** TEST SUCCEEDED **`, UI 테스트 10개 첫 시도 통과(`testQuickChipsCalendarBadgesSummaryRankingAndReminder` 263초). 계기: main 실행 50815671391(f8c098f)에서 이 테스트가 `tapChip("rest")`(503줄) 실패 — 실패 캡처가 홈이 아닌 캘린더(앞의 `tapTab("홈")` 이 먹히지 않음), 2회차는 앱 실행 직후 UI 조회 시간 초과(느린 러너). 이번 실행은 러너가 빨라(꽃 그림 모음 22초 vs 실패 실행 190초) 느린 상황에서의 재시도 경로는 아직 확인 안 됨 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/50922287913 |
| 기록 수정 (홈·캘린더 `PraiseRow` 길게 누르기 → '수정'·'삭제', `PraiseEditorSheet(editing:)` → `PraiseStore.update(_:content:category:)`, `source`·`createdAt`·`transcript` 유지, 취소 시 원본 그대로) | ✅ | 2026-12-24 PR #10, 커밋 c845f4e, 실행 51493706967(macos-26-intel): `** BUILD SUCCEEDED **`·`SELFTEST praiseEdit ok`(음성 기록 수정 시 출처·원문·작성 시각 유지, 카테고리 지우기, 빈 내용 거부, 500자 자르기, 저장소 다시 열어도 유지, 없는 기록 거부)·`SELFTEST PASS`·`** TEST SUCCEEDED **`, UI 테스트 10개 모두 첫 시도 통과(`testWriteRelaunchViewAndDeletePraise` 캘린더에서 수정 → 취소 → 저장 → 홈 반영, `testVoiceDictationSavesVoicePraise` 음성 기록 내용·카테고리 수정, 시각·'음성 기록' 유지). 캡처 `screenshots-pr` 브랜치 `uitest/07-edit-calendar-sheet.png`(제목 '뿌듯 수정', '글로 남긴 기록이에요' 안내, 내용 채워짐)·`08-edit-calendar-saved.png`·`09-edit-home-reflected.png`(홈 '길게 눌러 수정·삭제', 수정 내용 반영)·`04-edit-voice-sheet.png`·`05-edit-voice-saved.png`. 앞선 실행 51487931389 는 UI 테스트 컴파일 오류(`editor` 중복 선언)로 실패 → c845f4e 에서 고침. 실기기 확인은 아직 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/51493706967 |
| App Store 1.0 준비 (`PrivacyInfo.xcprivacy` 추적 없음·수집 없음·UserDefaults `CA92.1`·`1C8F.1`, ci/project.yml 앱·위젯 iPhone 전용 `TARGETED_DEVICE_FAMILY "1"`, 설정의 'iCloud 동기화 준비 중'·중복 '음성 기록' 행 제거, `UIDeviceFamily == [1]` 검사를 SwiftPM 단계에서 `dd-ui` 번들 검사로 이동) | ✅ | 2026-12-24 PR #12, 커밋 6f00ae6, 실행 51694148710(macos-26-intel): SwiftPM 빌드 확인 단계 통과(매니페스트 확인, UIDeviceFamily [1,2] 참고 출력), UI 테스트 10개 모두 첫 시도 통과·`** TEST SUCCEEDED **`. `dd-ui` 번들 검사 출력 줄은 로그가 캡처 폴더 목록에서 잘려 보이지 않았지만, 이 단계는 `[ "$BUNDLE_FAIL" = 0 ]` 일 때만 성공하고 `::error::` 표시가 없어 앱·위젯 모두 매니페스트·UIDeviceFamily [1] 조건을 통과한 것으로 봄. 사용자가 병합(main 107b35f). TestFlight 업로드·심사는 아직 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/51694148710 |
| 다국어 1.1 (한국어 기본 + 영어): `Resources/Localizable.xcstrings`(457개 키, 영어 복수형)·`InfoPlist.xcstrings`(앱 이름 뿌듯/ThreeCheers, 권한 문구 3개), 앱·위젯 문구 String Catalog 전환, 날짜·월 `L10n.locale`, 음성 인식 ko-KR/en-US, 설정 '언어 / Language'(시스템 따라가기·한국어·English) | ✅ | 2026-12-25 PR #13, 커밋 16e3595, 실행 51802162976(macos-26-intel): SwiftPM 빌드 `en.lproj`·`ko.lproj` 생성, en `CFBundleDisplayName` = ThreeCheers, 번역 검사 `L10N CHECK PASS`(SwiftPM 455개 키, ci/project.yml 앱+위젯 472개 키, 영어 누락 0). `dd-ui` 번들 검사 `BUNDLE_FAIL=0`: 앱·위젯 모두 UIDeviceFamily [1]·PrivacyInfo·ko/en `Localizable.strings`. UI 테스트 11개 모두 첫 시도 통과·`** TEST SUCCEEDED **` — 새 `EnglishLocaleUITests.testEnglishLocaleSmoke`(영어 시스템에서 탭·홈·설정 영어 → 앱 안에서 한국어 선택 시 바로 한국어 → 다시 켜도 유지 → 시스템 따라가기로 영어). 캡처 `screenshots-pr` 브랜치 `uitest/e1~e7-*.png`·`en-*.png`. 앞선 실행: 51786917721 영문 머리글 키 3개 누락으로 번역 검사 실패 → 0e2d966, 51787357387 UI 테스트 3개 실패(앱 안 언어 전환 미반영, 글자마다 App Group UserDefaults 를 새로 만들어 느려짐) → c6294f5 에서 캐시·@Observable 로 고침. 참고: '빌드 확인' 캡처 단계(6초 대기)는 느린 러너에서 일부 화면이 빈 화면으로 찍힘(실행 2·4 모두, 기존 현상). 실기기·TestFlight 영어 확인은 아직 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/51802162976 |
| 다국어 1.1 영문 미번역 수정 (PR #14): 홈 작성 도움 3줄, 캘린더·정원·Day by Day 요일(`TCDateFormat`), 기본 빠른 칩 8종 표시(`displayContent`)·Top 3 합산(`chip:<id>`), 위젯 언어 연동(`todayChipIDs`·`languageCode`·언어 변경 시 위젯 새로고침), 영어 복수형을 앱 언어 규칙으로(`locale: L10n.locale`) | ✅ | 2026-12-29 실행 52467390274(커밋 80a1fc3, macos-26-intel): 빌드·`L10N CHECK PASS`·`BUNDLE_FAIL=0`(en `CFBundleDisplayName` = ThreeCheers), UI 테스트 11개 모두 통과·`** TEST SUCCEEDED **`. 새 `EnglishLocaleUITests.testInAppEnglishOnKoreanSystem`(한국어로 기본 칩 '물 한 잔 마심' 기록 → 앱 안 English: 작성 도움 3줄 영어·한글 없음, 기록 `Drank water`, 캘린더 요일 7개 Sun…Sat, 이번 달 요약 "1 day recorded · 1 cheer", Top 3 `Drank water`) 통과. 80a1fc3 이후 커밋 f6bbe0e·fd947cc 는 UI 테스트 파일만 바꿈(Day by Day 캡처 위치, 시트 닫힘 대기 15초). 실행 52503773364 1번째 시도(f6bbe0e)에서 같은 테스트 통과 + 캡처 `uitest/e3-en-in-app-daybyday.png` 로 Day by Day x축 Sun Mon Tue Wed Thu Fri Sat 확인. 그 실행 자체는 느린 러너에서 UI 테스트 단계 110분 제한 초과(마지막 2개 미실행), 3번째 시도는 시뮬레이터 멈춤(UI 질의 20분 시간 초과·앱 실행 시간 초과), 2·4번째 시도와 52529363623(fd947cc) 2·3번째 시도는 러너 배정 실패(not acquired). 위젯 갤러리 이름·설명은 iOS 가 아이폰 언어로 보여 줌(앱 안 언어와 무관). 실기기·위젯 실제 표시는 TestFlight 로 아직 확인 전 https://github.com/s90378287-cyber/ThreeCheers/actions/runs/52467390274 |
| GitHub Actions 실행 | ✅ | 2026-12-16 실행 49816654486·49817027953·49820398504 는 결제 한도 문제로 시작되지 않았음. 사용자가 결제를 해결하고 저장소를 공개로 바꾼 뒤, macos-15 러너가 배정되지 않아(15분 대기 후 종료) `macos-26-intel` 로 옮김. 2026-12-17 실행 49950707652 부터 정상 실행 |

## 3. iPad Swift Playgrounds
| 항목 | 상태 | 비고 |
|---|---|---|
| ZIP 다운로드 → ThreeCheers.swiftpm 열기 | ⬜ | |
| 제목 둥근 고딕 (iPad 실행 시) | ⬜ | Playgrounds Prewarm 실패로 미확인. 폰트는 앱 번들에서 찾고, 없으면 시스템 폰트로 그려져 실행에는 지장 없음 |
| 실행 (▶︎) | ❌ | 2026-12-16 "Prewarm failed" (Documents 에 CurrentUser.txt 저장 권한 없음). Playgrounds 가 새로 만든 빈 앱도 iCloud·나의 iPad 모두에서 같은 오류 → 앱 코드가 아닌 Swift Playgrounds 쪽 문제. iPadOS 27 + Swift Playgrounds 4.7 의 알려진 버그라는 사용자 보고 있음 (Apple 공식 확인 없음) |
| 4개 탭 이동 (홈·캘린더·결산·설정) | ⬜ | 2026-12-21 기록하기 탭을 없애 5개 → 4개 |
| 텍스트 기록 → 홈 목록·개수 반영 | ⬜ | |
| 캘린더 점 표시, 결산 집계 | ⬜ | 이제 날짜 아래 '배지'(1·2·3개+)와 결산 Top 3 까지 포함. iPad 실행 자체가 아직 미확인 |
| 기록 알림 켜기·시간 변경 | ⬜ | 알림 권한 대화상자 동작은 실제 기기에서 확인 필요 |
| 실제 기록 30개 이상에서 앱을 열 때 "그때의 뿌듯" 표시 | ⬜ | 실제 사용 기록으로만 확인 가능 |
| 큰 글자(손쉬운 사용 > 더 큰 텍스트) 레이아웃 | ⬜ | |
| SwiftData 영구 저장 (앱 재실행 후 기록 유지) | ⬜ | 구현됨. 시뮬레이터 자체 점검은 통과, 실제 기기에서 직접 확인은 아직 |
| 마이크 녹음 · 한국어 음성 인식 | ⬜ | 구현됨(`Services/Speech/SpeechTranscriber.swift`). 시뮬레이터에서는 흉내 낸 문장으로만 확인. 실제 마이크·권한은 Playgrounds 앱 설정 > 기능에서 마이크·음성 인식 추가 후 확인 필요 |

## 4. iPhone (TestFlight)
| 항목 | 상태 | 비고 |
|---|---|---|
| Apple 개발자 프로그램 가입, 번들 ID·팀 설정 | ⬜ | Package.swift TODO |
| Playgrounds 에서 App Store Connect 업로드 | ⬜ | |
| TestFlight 로 iPhone 설치·실행 | ⬜ | |
| VoiceOver 읽기 순서 | ⬜ | |

## 5. Mac 필요 (클라우드 Mac 대여 가능)
| 항목 | 상태 | 비고 |
|---|---|---|
| 위젯 (WidgetKit 확장) 실제 홈 화면·잠금 화면 | ⬜ | CI 컴파일·미리보기만 확인(위 2번). Playgrounds 로는 위젯 확장을 만들 수 없어 실기기 설치는 Mac(서명·App Group) 필요 |
| iCloud 동기화 (CloudKit) | ⬜ | Playgrounds 에서는 제한 가능성 큼 |
