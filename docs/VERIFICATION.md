# 검증 체크리스트

> 규칙: 근거 없이 "완료"로 표시하지 않는다.
> 상태 표기: ⬜ 미확인 · ✅ 확인됨(날짜·환경·근거 기록) · ❌ 문제 있음(이슈 기록)

## 현재 상태 요약 (2026-12-16)
- 개발 환경: Mac 없음. Windows·클라우드(Claude Code) → GitHub → iPad Swift Playgrounds → TestFlight → iPhone
- 컴파일: ✅ GitHub Actions 에서 시뮬레이터용 빌드 성공 (아래 2번). 기기 실행은 아직 미확인
- 이름·제목 폰트: 앱 이름 **뿌듯**, 화면 제목은 **나눔스퀘어라운드 ExtraBold**(섹션 제목 Bold) — 홈 제목 "오늘의 뿌듯" (아래 2번)
- 테마: 밝은 종이빛 바탕(`#FCFBFE`) + 라일락 기본, 설정에서 연핑크·연블루·연두·레몬 밀키 파스텔 테마로 변경 (아래 2번)
- 이번에 추가: **빠른 뿌듯 칩 · 캘린더 배지 · 가장 많이 한 뿌듯 Top 3 · 기록 알림(매일 밤 9시 30분)** (아래 2번 마지막 줄들)
- 실행 확인: 없음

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
| 자동화 워크플로 파일 수정 | ❌ | GitHub 앱에 `workflows` 권한이 없어 `.github/workflows/ios-build.yml` push 가 거부됨. 그래서 (1) 설정 캡처에 `-reminderEnabled` 인자를 넘기는 수정, (2) 새 캡처의 한국어 이름표를 못 넣음. screenshots 브랜치의 새 캡처는 파일 이름 그대로(`chips-…`) 올라간다 |
| 한 달 뿌듯 정원 — 꽃 결정·칸 계산 (12달 모두 다른 꽃, 같은 달 같은 꽃, 해마다 다른 1월, 35칸/28칸, 다른 달 기록 제외) | ⬜ | DEBUG 자체 점검 `SELFTEST garden ok` 로 확인 예정 |
| 한 달 뿌듯 정원 — 화면 (결산 맨 위, 오늘 칸 꽃, 지난달로 넘기면 꽃 바뀜, 다시 켜도 같은 꽃, 연핑크 테마) | ⬜ | 자동 사용 테스트 `testQuickChipsCalendarBadgesSummaryRankingAndReminder` 캡처로 확인 예정 |

## 3. iPad Swift Playgrounds
| 항목 | 상태 | 비고 |
|---|---|---|
| ZIP 다운로드 → ThreeCheers.swiftpm 열기 | ⬜ | |
| 제목 둥근 고딕 (iPad 실행 시) | ⬜ | Playgrounds Prewarm 실패로 미확인. 폰트는 앱 번들에서 찾고, 없으면 시스템 폰트로 그려져 실행에는 지장 없음 |
| 실행 (▶︎) | ❌ | 2026-12-16 "Prewarm failed" (Documents 에 CurrentUser.txt 저장 권한 없음). Playgrounds 가 새로 만든 빈 앱도 iCloud·나의 iPad 모두에서 같은 오류 → 앱 코드가 아닌 Swift Playgrounds 쪽 문제. iPadOS 27 + Swift Playgrounds 4.7 의 알려진 버그라는 사용자 보고 있음 (Apple 공식 확인 없음) |
| 5개 탭 이동 | ⬜ | |
| 텍스트 기록 → 홈 목록·개수 반영 | ⬜ | |
| 캘린더 점 표시, 결산 집계 | ⬜ | 이제 날짜 아래 '배지'(1·2·3개+)와 결산 Top 3 까지 포함. iPad 실행 자체가 아직 미확인 |
| 기록 알림 켜기·시간 변경 | ⬜ | 알림 권한 대화상자 동작은 실제 기기에서 확인 필요 |
| 실제 기록 30개 이상에서 앱을 열 때 "그때의 뿌듯" 표시 | ⬜ | 실제 사용 기록으로만 확인 가능 |
| 큰 글자(손쉬운 사용 > 더 큰 텍스트) 레이아웃 | ⬜ | |
| SwiftData 영구 저장 (앱 재실행 후 기록 유지) | ⬜ | 구현됨. 시뮬레이터 자체 점검은 통과, 실제 기기에서 직접 확인은 아직 |
| 마이크 녹음 · 한국어 음성 인식 | ⬜ | 미구현 |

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
| 위젯 (WidgetKit 확장) | ⬜ | Playgrounds 불가 |
| iCloud 동기화 (CloudKit) | ⬜ | Playgrounds 에서는 제한 가능성 큼 |
