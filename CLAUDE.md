# CLAUDE.md — ThreeCheers (앱 이름: 칭찬셋)

> 이 파일은 초안이다. 별도로 작성한 "마스터 지침"이 있으면 이 내용을 그것으로 교체하거나 합친다.

## 프로젝트 개요
- 프로젝트명: **ThreeCheers** / 앱 표시 이름: **칭찬셋**
- 하루의 나를 칭찬하는 기록을 남기는 iOS 네이티브 앱 (SwiftUI)
- 최소 지원: iOS 17 (SwiftData, Observation 사용 예정)
- 개발 환경: Windows에서 코드 작성 → 호환되는 Mac + Xcode에서 최종 빌드·검증

## 절대 규칙
1. **Mac/Xcode에서 실제로 빌드하기 전에는 "빌드 성공", "동작 확인" 같은 표현을 쓰지 않는다.**
   검증 결과는 `docs/VERIFICATION.md`의 표에 근거와 함께 기록한다.
2. **가짜 사용자 기록을 실제 데이터처럼 화면에 넣지 않는다.** 데이터가 없으면 빈 상태 화면을 보여 준다.
   `#Preview` 에서 예시 데이터가 필요하면 `PreviewSamples` 처럼 이름으로 예시임을 드러내고, 앱 실행 경로에서는 절대 쓰지 않는다.
3. 아직 구현되지 않은 기능은 `FeatureFlags` 로 끄고, UI에서 **비활성 + "준비 중" 배지**로 표시한다.
4. 비밀 값(API 키 등)은 커밋하지 않는다. `.gitignore` 를 지킨다.

## 구조
```
ThreeCheers/
  App/            앱 진입점, 탭 구성
  DesignSystem/   색상·폰트·간격 토큰 + 공통 컴포넌트 (접두사 TC)
  Models/         PraiseEntry 등 순수 데이터 모델
  Data/           PraiseRepository 프로토콜, 구현체, PraiseStore(@Observable)
  Features/       화면별 폴더 (Home, Calendar, Compose, Summary, Settings)
  Services/       음성 녹음·음성 인식·iCloud 동기화 프로토콜 (구현은 추후)
  Resources/      Assets, Info.plist(XcodeGen이 생성)
ThreeCheersWidget/  WidgetKit 확장 자리
WebPreview/         브라우저용 디자인 미리보기 (실제 SwiftUI 아님)
docs/               검증 체크리스트 등 문서
project.yml         XcodeGen 설정 — Mac에서 .xcodeproj 생성
```

## 코딩 규칙
- 화면은 기능별 작은 컴포넌트로 나눈다. 한 파일에 한 주요 View.
- 색상·폰트·간격은 반드시 `TCColor`, `TCFont`, `TCSpacing`, `TCRadius` 토큰을 사용한다. 하드코딩 금지.
- View는 저장소 구현을 직접 알지 않는다. `@Environment(PraiseStore.self)` 만 사용한다.
- 저장 방식 교체(메모리 → SwiftData)는 `PraiseRepository` 구현체만 바꿔서 해결한다.
- 사용자에게 보이는 문구는 한국어, 해요체.
- 날짜 표시는 `ko_KR` 로케일.

## 디자인 방향
- 따뜻한 크림색 배경, 라벤더·피치 포인트 컬러
- 미니멀, 둥근 모서리 카드, 감성적인 세리프 제목
- iPhone 세로 화면 기준, 현재는 라이트 모드 고정 (다크 모드는 토큰만 분리해 둠)

## 검증 구분
- Windows/클라우드: 파일 구조, 코드 리뷰, 웹 미리보기
- iPad Swift Playgrounds: SwiftUI 화면 실행 확인 (일부)
- Mac + Xcode: 컴파일, 시뮬레이터, SwiftData, 마이크·음성 인식, CloudKit, WidgetKit, 배포 — **필수**
