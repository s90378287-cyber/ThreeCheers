# 칭찬셋 화면 캡처

- 커밋: [`a16f996`](https://github.com/s90378287-cyber/ThreeCheers/commit/a16f9964dc6b4288f3fbde11df3bd33ad1ff184a)
- 기기: iPhone 17 Pro (iOS-26-2) 시뮬레이터 (GitHub Actions)
- 시각: 2026-12-16 19:22 (한국 시간)

## 화면 (빈 상태)

실제 SwiftUI 실행 화면이에요. 가짜 기록 없이 비어 있는 상태로 캡처해요.

| 홈 | 캘린더 | 기록하기 |
|---|---|---|
| <img src="1-home.png" width="260"> | <img src="2-calendar.png" width="260"> | <img src="3-compose.png" width="260"> |

| 칭찬 작성 | 결산 | 설정 |
|---|---|---|
| <img src="4-compose-editor.png" width="260"> | <img src="5-summary.png" width="260"> | <img src="6-settings.png" width="260"> |

## 자동 사용 테스트: ✅ 통과

앱을 사람처럼 조작해요: 텍스트 기록 → 저장 → 앱 재시작 → 캘린더·결산 확인 → 길게 눌러 삭제 → 재시작.
화면의 `[UI test …]` 기록은 테스트가 만들고 마지막에 지우는 테스트용 기록이에요.

| 1. 시작 | 2. 작성 | 3. 저장 후 홈 | 4. 앱 재시작 후 |
|---|---|---|---|
| <img src="uitest/01-home-start.png" width="260"> | <img src="uitest/02-editor-filled.png" width="260"> | <img src="uitest/03-home-saved.png" width="260"> | <img src="uitest/04-home-after-relaunch.png" width="260"> |

| 5. 캘린더 | 6. 결산 | 7. 삭제 후 | 8. 재시작 후 삭제 유지 |
|---|---|---|---|
| <img src="uitest/05-calendar.png" width="260"> | <img src="uitest/06-summary.png" width="260"> | <img src="uitest/07-home-deleted.png" width="260"> | <img src="uitest/08-home-after-delete-relaunch.png" width="260"> |

