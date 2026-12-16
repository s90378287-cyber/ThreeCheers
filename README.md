# ThreeCheers — 뿌듯

오늘의 뿌듯을 남기는 기록 앱 (iOS, SwiftUI)

> ⚠️ 현재 상태: 코드 작성 단계. 실행·컴파일 결과는 [docs/VERIFICATION.md](docs/VERIFICATION.md) 에 기록합니다.

## 개발 방식 (Mac 없이)

```
Windows · 클라우드 (Claude Code)  →  GitHub  →  iPad Swift Playgrounds  →  TestFlight  →  iPhone
         코드 작성                   저장 +       실행·확인·제출                     설치해서 사용
                                  자동 빌드 검사
```

- 앱 코드는 **`ThreeCheers.swiftpm`** 하나에 모두 들어 있습니다. iPad Swift Playgrounds 와 Mac Xcode 모두 이 폴더를 그대로 엽니다.
- `main` 에 push 하면 GitHub Actions 의 Mac 서버가 **실제로 컴파일**합니다. 결과는 저장소의 **Actions** 탭이나 커밋 옆 ✅ / ❌ 로 확인합니다.
- 컴파일 후 iPhone 시뮬레이터에서 앱을 실행해 **화면을 캡처**합니다. 👉 [screenshots 브랜치](https://github.com/s90378287-cyber/ThreeCheers/tree/screenshots) 에서 바로 볼 수 있어요.
- 이어서 **자동 사용 테스트**(UI 테스트)가 사람처럼 앱을 조작해요: 빠른 칩 탭 → 캘린더 배지 → 결산 Top 3 → 기록 알림 켜기/끄기 → 글로 기록 → 저장 → 앱 재시작 → 그때의 뿌듯 → 캘린더 → 결산(주간·월간·연간) → 길게 눌러 삭제 → 재시작. 단계별 화면도 같은 브랜치에 올라가요. (`ci/project.yml`, `ci/UITests/` — CI 전용, Playgrounds 앱에는 들어가지 않아요)

> ⚠️ 2026-12 현재 iPadOS 27.2.1 + 최신 Swift Playgrounds 에서는 Playgrounds 가 만든 빈 앱도 "Prewarm failed" 로 실행되지 않습니다 (Playgrounds 쪽 문제). 고쳐질 때까지 화면 확인은 위 시뮬레이터 캡처로 합니다.

## iPad 에서 열기

1. iPad 에 **Swift Playgrounds** 를 설치합니다. (App Store, 무료)
2. iPad Safari 에서 GitHub 저장소를 열고 **Code → Download ZIP** 을 누릅니다.
3. **파일** 앱 → 다운로드 폴더에서 ZIP 을 눌러 압축을 풉니다.
4. 풀린 폴더 안의 **ThreeCheers.swiftpm** 을 누르면 Swift Playgrounds 로 열립니다.
5. 오른쪽 위 ▶︎ (실행) 을 누릅니다.

새 코드를 받을 때는 2~4 를 다시 합니다. iPad 에서 직접 고친 내용은 자동으로 GitHub 에 올라가지 않으니, 고쳤다면 어떤 파일을 고쳤는지 알려 주세요.

## iPhone 에 설치하기 (TestFlight)

Apple 개발자 프로그램 가입이 필요합니다 (연 $99).

1. Swift Playgrounds → 앱 설정에서 팀(개발자 계정)을 선택하고 번들 ID 를 확인합니다.
2. **App Store Connect 에 업로드**를 누릅니다.
3. App Store Connect 웹사이트에서 TestFlight 테스터로 본인을 추가합니다.
4. iPhone 에 **TestFlight** 앱을 설치하고 뿌듯을 설치합니다.

## 지금 들어 있는 것
- 하단 5개 탭: 홈 · 캘린더 · 기록하기 · 결산 · 설정
- **빠른 뿌듯 칩**: 홈·기록하기 탭에서 '물 한 잔 마심', '할 일 1개 끝냄' 같은 칩을 한 번 누르면 글로 쓰지 않아도 바로 오늘의 뿌듯으로 저장됩니다 (가벼운 진동과 "+1" 표시)
- 뿌듯 기록 작성 (카테고리 선택), 오늘 목록·개수, 길게 눌러 삭제
- **캘린더 배지**: 기록한 날 날짜 아래에 그날 개수만큼 배지가 채워집니다 (1개 작은 동그라미 · 2개 큰 동그라미 · 3개 이상 반짝이). 달력 아래에 "이번 달 12일 동안 뿌듯 34개" 요약
- **한 달 뿌듯 정원** — 달마다 다른 꽃이 피는 결산 정원: 결산 맨 위에 그 달 날짜를 7칸씩 늘어놓고, 뿌듯을 남긴 날에 그 달의 꽃(12종 중 하나)이 핍니다. 기록 없는 날은 잔디, 1개 봉오리 · 2개 조금 핀 꽃 · 3개 이상 활짝 핀 꽃. 색은 고른 테마를 따릅니다
- 결산(주간/월간/연간 · 지난 기간 넘겨 보기) — 흐름 막대그래프, 카테고리 도넛, 요일·시간대 패턴, 연간 하이라이트와 "한 해의 뿌듯 지도"
- **가장 많이 한 뿌듯 Top 3**: 결산에서 그 기간에 같은 뿌듯을 몇 번 남겼는지 1·2·3 순위로 보여 줍니다
- **기록 알림**: 설정에서 켜면 매일 밤 9시 30분(시간 변경 가능)에 "오늘 물 한 잔 마신 것도 뿌듯해요. 10초만 눌러 볼까요?" 알림을 보냅니다. 기기 안에서만 예약하는 로컬 알림이고, 권한은 스위치를 켤 때 한 번만 묻습니다
- 기록이 30개 이상 쌓이면 앱을 열 때 홈에 예전 기록 하나를 무작위로 보여 주는 "그때의 뿌듯"
- 공통 디자인 시스템 (`ThreeCheers.swiftpm/DesignSystem`)
- **밝은 바탕 + 테마 색상**: 바탕을 밝은 종이빛으로 바꾸고, 설정에서 라일락(기본)·연핑크·연블루·연두·레몬 다섯 가지 밀키 파스텔 테마를 골라 모든 화면에 바로 적용합니다 (앱을 다시 켜도 기억)
- **제목 둥근 고딕**: 나눔스퀘어라운드 ExtraBold(화면 제목)·Bold(섹션 제목)를 앱에 넣어 실행할 때 등록합니다. 폰트 파일 `ThreeCheers.swiftpm/Resources`, 라이선스 `docs/fonts/NanumSquareRound-OFL.txt` (OFL 1.1).
- **기기 저장(SwiftData)**: 앱을 종료해도 기록이 남습니다 (iCloud 동기화는 아직 없음)

## 준비 중 (UI 에서 비활성 + "준비 중" 표시)
음성 기록 · 한국어 음성 인식 · iCloud 동기화 · 위젯

위젯과 iCloud 동기화는 Swift Playgrounds 로 만들 수 없거나 제한이 있어, 나중에 Mac(클라우드 Mac 대여 포함)이 필요합니다.

## 웹 디자인 미리보기
`WebPreview/index.html` 을 브라우저로 엽니다. 실제 SwiftUI 실행이 아니라 디자인 확인용입니다.

## 폴더 구조
[CLAUDE.md](CLAUDE.md) 참고.
