# ThreeCheersWidget (준비 중)

WidgetKit 확장 자리입니다. 아직 코드와 타깃이 없습니다.

> Swift Playgrounds 는 위젯 같은 앱 확장을 만들 수 없습니다. 위젯을 만들 때는 Mac(클라우드 Mac 대여 포함)에서
> `ThreeCheers.swiftpm` 을 Xcode 프로젝트로 옮기고 위젯 타깃을 추가해야 합니다.

## 구현 순서 (Mac + Xcode 필요)
1. SwiftData 영구 저장을 먼저 완성한다. 위젯은 앱과 데이터를 공유해야 한다.
2. App Group 을 만든다 (예: `group.<bundle id>`). 앱과 위젯 모두에 capability 추가.
3. SwiftData `ModelConfiguration` 의 저장 위치를 App Group 컨테이너로 지정한다.
4. Xcode 프로젝트에 Widget Extension 타깃 `ThreeCheersWidget` 을 추가하고 앱에 포함시킨다.
5. 위젯 후보: "오늘의 칭찬 n개" 소형 위젯, 탭하면 기록하기 화면으로 이동 (딥링크).
6. 실기기 홈 화면에서 표시·갱신을 확인한다.

구현 후 `FeatureFlags.widgets` 를 true 로 바꾼다.
