# 뿌듯 화면 캡처

- 커밋: [`af290c1`](https://github.com/s90378287-cyber/ThreeCheers/commit/af290c1b1e1e75539ea62ca41dac2f134e0a364a)
- 기기: iPhone 17 Pro (iOS-26-5) 시뮬레이터 (GitHub Actions)
- 시각: 2026-12-30 17:39 (한국 시간)

## 화면 (빈 상태)

실제 SwiftUI 실행 화면이에요. 가짜 기록 없이 비어 있는 상태로 캡처해요.

| 홈 | 캘린더 | 칭찬 작성 |
|---|---|---|
| <img src="1-home.png" width="260"> | <img src="2-calendar.png" width="260"> | <img src="3-compose-editor.png" width="260"> |

| 결산 | 설정 |
|---|---|
| <img src="4-summary.png" width="260"> | <img src="5-settings.png" width="260"> |

## 영어 화면 (-AppleLanguages "(en)")

| Home | Calendar | Compose |
|---|---|---|
| <img src="en-1-home.png" width="260"> | <img src="en-2-calendar.png" width="260"> | <img src="en-3-compose-editor.png" width="260"> |

| Recap | Settings |
|---|---|
| <img src="en-4-summary.png" width="260"> | <img src="en-5-settings.png" width="260"> |

## 자동 사용 테스트: ✅ 통과

앱을 사람처럼 조작해요: 텍스트 기록 → 저장 → 앱 재시작 → 그때의 뿌듯 → 캘린더 → 결산(주간·월간·연간) → 길게 눌러 삭제 → 재시작.
화면의 `[UI test …]` 기록은 테스트가 만들고 마지막에 지우는 테스트용 기록이에요.

| 1. chips-home-empty | 2. custom-chip-add-button | 3. flower-gallery | 4. home-seed-arrival |
|---|---|---|---|
| <img src="uitest/01-chips-home-empty.png" width="260"> | <img src="uitest/01-custom-chip-add-button.png" width="260"> | <img src="uitest/01-flower-gallery.png" width="260"> | <img src="uitest/01-home-seed-arrival.png" width="260"> |

| 5. 시작 | 6. reminder-on-default | 7. settings-widget-preview | 8. 홈 3칸 · 0/3 |
|---|---|---|---|
| <img src="uitest/01-home-start.png" width="260"> | <img src="uitest/01-reminder-on-default.png" width="260"> | <img src="uitest/01-settings-widget-preview.png" width="260"> | <img src="uitest/01-slots-home-0of3.png" width="260"> |

| 9. theme-settings-default | 10. voice-sheet-listening | 11. chips-home-one | 12. custom-chip-editor |
|---|---|---|---|
| <img src="uitest/01-theme-settings-default.png" width="260"> | <img src="uitest/01-voice-sheet-listening.png" width="260"> | <img src="uitest/02-chips-home-one.png" width="260"> | <img src="uitest/02-custom-chip-editor.png" width="260"> |

| 13. 작성 | 14. reminder-time-8am | 15. settings-widget-preview-medium | 16. 홈 3칸 · 1/3 |
|---|---|---|---|
| <img src="uitest/02-editor-filled.png" width="260"> | <img src="uitest/02-reminder-time-8am.png" width="260"> | <img src="uitest/02-settings-widget-preview-medium.png" width="260"> | <img src="uitest/02-slots-home-1of3.png" width="260"> |

| 17. summary-garden-seed | 18. theme-lilac-home | 19. voice-sheet-done | 20. chips-calendar-one |
|---|---|---|---|
| <img src="uitest/02-summary-garden-seed.png" width="260"> | <img src="uitest/02-theme-lilac-home.png" width="260"> | <img src="uitest/02-voice-sheet-done.png" width="260"> | <img src="uitest/03-chips-calendar-one.png" width="260"> |

| 21. custom-chip-duplicate | 22. 저장 후 홈 | 23. home-voice-saved | 24. reminder-after-relaunch |
|---|---|---|---|
| <img src="uitest/03-custom-chip-duplicate.png" width="260"> | <img src="uitest/03-home-saved.png" width="260"> | <img src="uitest/03-home-voice-saved.png" width="260"> | <img src="uitest/03-reminder-after-relaunch.png" width="260"> |

| 25. settings-widget-preview-lock | 26. 홈 3칸 · 2/3 | 27. theme-settings-pink | 28. chips-calendar-two |
|---|---|---|---|
| <img src="uitest/03-settings-widget-preview-lock.png" width="260"> | <img src="uitest/03-slots-home-2of3.png" width="260"> | <img src="uitest/03-theme-settings-pink.png" width="260"> | <img src="uitest/04-chips-calendar-two.png" width="260"> |

| 29. custom-chip-home | 30. deeplink-garden | 31. 음성 기록 수정 | 32. 앱 재시작 후 |
|---|---|---|---|
| <img src="uitest/04-custom-chip-home.png" width="260"> | <img src="uitest/04-deeplink-garden.png" width="260"> | <img src="uitest/04-edit-voice-sheet.png" width="260"> | <img src="uitest/04-home-after-relaunch.png" width="260"> |

| 33. reminder-off | 34. 홈 3칸 · 3/3 축하 | 35. theme-pink-home | 36. chips-home-three |
|---|---|---|---|
| <img src="uitest/04-reminder-off.png" width="260"> | <img src="uitest/04-slots-home-3of3-celebration.png" width="260"> | <img src="uitest/04-theme-pink-home.png" width="260"> | <img src="uitest/05-chips-home-three.png" width="260"> |

| 37. custom-chip-after-relaunch | 38. 바로 쓰기 주소 → 글 작성 | 39. 음성 기록 수정 저장 | 40. 그때의 뿌듯 |
|---|---|---|---|
| <img src="uitest/05-custom-chip-after-relaunch.png" width="260"> | <img src="uitest/05-deeplink-write.png" width="260"> | <img src="uitest/05-edit-voice-saved.png" width="260"> | <img src="uitest/05-home-past-praise.png" width="260"> |

| 41. reminder-off-after-relaunch | 42. 3/3 재시작 (축하 반복 없음) | 43. theme-blue-home | 44. 캘린더 |
|---|---|---|---|
| <img src="uitest/05-reminder-off-after-relaunch.png" width="260"> | <img src="uitest/05-slots-home-3of3-relaunch.png" width="260"> | <img src="uitest/05-theme-blue-home.png" width="260"> | <img src="uitest/06-calendar.png" width="260"> |

| 45. chips-calendar | 46. custom-chip-ranking | 47. 4개째 (3칸 유지) | 48. theme-mint-home |
|---|---|---|---|
| <img src="uitest/06-chips-calendar.png" width="260"> | <img src="uitest/06-custom-chip-ranking.png" width="260"> | <img src="uitest/06-slots-home-4-list.png" width="260"> | <img src="uitest/06-theme-mint-home.png" width="260"> |

| 49. voice-permission-denied | 50. custom-chip-manage | 51. 캘린더 · 길게 눌러 수정 | 52. 홈 작성 도움 카드 |
|---|---|---|---|
| <img src="uitest/06-voice-permission-denied.png" width="260"> | <img src="uitest/07-custom-chip-manage.png" width="260"> | <img src="uitest/07-edit-calendar-sheet.png" width="260"> | <img src="uitest/07-home-prompt-hint.png" width="260"> |

| 53. 3칸 테스트 정리 | 54. summary-garden | 55. theme-lemon-home | 56. custom-chip-edit-builtin |
|---|---|---|---|
| <img src="uitest/07-slots-home-cleaned.png" width="260"> | <img src="uitest/07-summary-garden.png" width="260"> | <img src="uitest/07-theme-lemon-home.png" width="260"> | <img src="uitest/08-custom-chip-edit-builtin.png" width="260"> |

| 57. 캘린더 · 수정 저장 | 58. summary-garden-prev-month | 59. theme-settings-restored | 60. custom-chip-manage-hidden |
|---|---|---|---|
| <img src="uitest/08-edit-calendar-saved.png" width="260"> | <img src="uitest/08-summary-garden-prev-month.png" width="260"> | <img src="uitest/08-theme-settings-restored.png" width="260"> | <img src="uitest/09-custom-chip-manage-hidden.png" width="260"> |

| 61. 홈 · 수정 반영 | 62. summary-garden-pink | 63. chips-summary-week | 64. custom-chip-context-menu |
|---|---|---|---|
| <img src="uitest/09-edit-home-reflected.png" width="260"> | <img src="uitest/09-summary-garden-pink.png" width="260"> | <img src="uitest/10-chips-summary-week.png" width="260"> | <img src="uitest/10-custom-chip-context-menu.png" width="260"> |

| 65. 결산 · 주간 | 66. custom-chip-deleted | 67. summary-bouquet-quarter | 68. 결산 · 월간 |
|---|---|---|---|
| <img src="uitest/10-summary.png" width="260"> | <img src="uitest/11-custom-chip-deleted.png" width="260"> | <img src="uitest/11-summary-bouquet-quarter.png" width="260"> | <img src="uitest/11-summary-month.png" width="260"> |

| 69. zz-fail-testQuickChipsCalendarBadgesSummaryRankingAndReminder | 70. bouquet-gift-sheet | 71. 연간 결산 | 72. summary-bouquet-year |
|---|---|---|---|
| <img src="uitest/11-zz-fail-testQuickChipsCalendarBadgesSummaryRankingAndReminder.png" width="260"> | <img src="uitest/12-bouquet-gift-sheet.png" width="260"> | <img src="uitest/12-summary-year.png" width="260"> | <img src="uitest/13-summary-bouquet-year.png" width="260"> |

| 73. 연간 결산 (아래) | 74. 연간 결산 (끝) | 75. year-card-sheet | 76. chips-summary-year |
|---|---|---|---|
| <img src="uitest/13-summary-year-more.png" width="260"> | <img src="uitest/14-summary-year-end.png" width="260"> | <img src="uitest/14-year-card-sheet.png" width="260"> | <img src="uitest/15-chips-summary-year.png" width="260"> |

| 77. 삭제 후 | 78. chips-summary-year-ranking | 79. 재시작 후 삭제 유지 | 80. settings-reminder-off |
|---|---|---|---|
| <img src="uitest/15-home-deleted.png" width="260"> | <img src="uitest/16-chips-summary-year-ranking.png" width="260"> | <img src="uitest/16-home-after-delete-relaunch.png" width="260"> | <img src="uitest/17-settings-reminder-off.png" width="260"> |

| 81. settings-reminder-on | 82. chips-home-cleaned | 83. 영어 · 홈 | 84. en-in-app-home |
|---|---|---|---|
| <img src="uitest/18-settings-reminder-on.png" width="260"> | <img src="uitest/19-chips-home-cleaned.png" width="260"> | <img src="uitest/e1-en-home.png" width="260"> | <img src="uitest/e1-en-in-app-home.png" width="260"> |

| 85. 영어 · 캘린더 | 86. en-in-app-calendar | 87. en-in-app-daybyday | 88. 영어 · 결산 |
|---|---|---|---|
| <img src="uitest/e2-en-calendar.png" width="260"> | <img src="uitest/e2-en-in-app-calendar.png" width="260"> | <img src="uitest/e3-en-in-app-daybyday.png" width="260"> | <img src="uitest/e3-en-summary.png" width="260"> |

| 89. en-in-app-summary | 90. 영어 · 설정 | 91. 앱 안에서 한국어 선택 | 92. zz-fail-testEnglishLocaleSmoke |
|---|---|---|---|
| <img src="uitest/e4-en-in-app-summary.png" width="260"> | <img src="uitest/e4-en-settings.png" width="260"> | <img src="uitest/e5-lang-settings-ko.png" width="260"> | <img src="uitest/e5-zz-fail-testEnglishLocaleSmoke.png" width="260"> |

| 93. 한국어 선택 · 홈 | 94. 시스템 따라가기 → 영어 | 95. flowers-lilac | 96. flowers-mint |
|---|---|---|---|
| <img src="uitest/e6-lang-home-ko.png" width="260"> | <img src="uitest/e7-lang-settings-en.png" width="260"> | <img src="uitest/g1-flowers-lilac.png" width="260"> | <img src="uitest/g1-flowers-mint.png" width="260"> |

| 97. flowers-pink | 98. -bouquet-richness-lilac | 99. -bouquet-richness-mint | 100. -bouquet-richness-pink |
|---|---|---|---|
| <img src="uitest/g1-flowers-pink.png" width="260"> | <img src="uitest/g10-bouquet-richness-lilac.png" width="260"> | <img src="uitest/g10-bouquet-richness-mint.png" width="260"> | <img src="uitest/g10-bouquet-richness-pink.png" width="260"> |

| 101. -widgets-lilac | 102. -widgets-mint | 103. -widgets-pink | 104. heads-lilac |
|---|---|---|---|
| <img src="uitest/g11-widgets-lilac.png" width="260"> | <img src="uitest/g11-widgets-mint.png" width="260"> | <img src="uitest/g11-widgets-pink.png" width="260"> | <img src="uitest/g2-heads-lilac.png" width="260"> |

| 105. heads-mint | 106. heads-pink | 107. garden-lilac | 108. garden-mint |
|---|---|---|---|
| <img src="uitest/g2-heads-mint.png" width="260"> | <img src="uitest/g2-heads-pink.png" width="260"> | <img src="uitest/g3-garden-lilac.png" width="260"> | <img src="uitest/g3-garden-mint.png" width="260"> |

| 109. garden-pink | 110. bouquet-quarter-lilac | 111. bouquet-quarter-mint | 112. bouquet-quarter-pink |
|---|---|---|---|
| <img src="uitest/g3-garden-pink.png" width="260"> | <img src="uitest/g4-bouquet-quarter-lilac.png" width="260"> | <img src="uitest/g4-bouquet-quarter-mint.png" width="260"> | <img src="uitest/g4-bouquet-quarter-pink.png" width="260"> |

| 113. bouquet-year-lilac | 114. bouquet-year-mint | 115. bouquet-year-pink | 116. bouquet-empty-lilac |
|---|---|---|---|
| <img src="uitest/g5-bouquet-year-lilac.png" width="260"> | <img src="uitest/g5-bouquet-year-mint.png" width="260"> | <img src="uitest/g5-bouquet-year-pink.png" width="260"> | <img src="uitest/g6-bouquet-empty-lilac.png" width="260"> |

| 117. bouquet-empty-mint | 118. bouquet-empty-pink | 119. bouquet-card-lilac | 120. bouquet-card-mint |
|---|---|---|---|
| <img src="uitest/g6-bouquet-empty-mint.png" width="260"> | <img src="uitest/g6-bouquet-empty-pink.png" width="260"> | <img src="uitest/g7-bouquet-card-lilac.png" width="260"> | <img src="uitest/g7-bouquet-card-mint.png" width="260"> |

| 121. bouquet-card-pink | 122. year-card-lilac | 123. year-card-mint | 124. year-card-pink |
|---|---|---|---|
| <img src="uitest/g7-bouquet-card-pink.png" width="260"> | <img src="uitest/g8-year-card-lilac.png" width="260"> | <img src="uitest/g8-year-card-mint.png" width="260"> | <img src="uitest/g8-year-card-pink.png" width="260"> |

| 125. year-card-empty-lilac | 126. year-card-empty-mint | 127. year-card-empty-pink | 128. share-bouquet-quarter-lilac |
|---|---|---|---|
| <img src="uitest/g9-year-card-empty-lilac.png" width="260"> | <img src="uitest/g9-year-card-empty-mint.png" width="260"> | <img src="uitest/g9-year-card-empty-pink.png" width="260"> | <img src="uitest/zz-share-bouquet-quarter-lilac.png" width="260"> |

| 129. share-year-card-lilac |
|---|
| <img src="uitest/zz-share-year-card-lilac.png" width="260"> |

