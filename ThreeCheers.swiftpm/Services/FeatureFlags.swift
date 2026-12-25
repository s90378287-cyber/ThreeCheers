import Foundation

/// 기능 켜고 끄기.
/// false 인 기능은 출시 화면에 보이지 않게 숨긴다 (App Store 심사 2.1 — 미완성 기능 노출 금지).
/// 실제 구현과 Mac 실기기 검증이 끝난 뒤에만 true 로 바꾼다.
enum FeatureFlags {
    /// 음성 기록 (2026-12-16 켬 — 말하면 실시간 받아쓰기 후 글로 저장, 녹음 파일은 남기지 않음. 마이크 권한 필요)
    static let voiceRecording = true
    /// 음성 인식 (2026-12-16 켬 — 앱 언어에 맞춰 Speech ko-KR / en-US, 기기 안 인식 우선·안 되면 서버 인식. 권한 필요)
    static let speechRecognition = true
    /// SwiftData 영구 저장 (2026-12-16 켬. CI 시뮬레이터 자체 점검으로 저장·재열기·수정·삭제 확인)
    static let persistentStorage = true
    /// iCloud 동기화 (CloudKit, Apple 개발자 계정 필요). 꺼져 있는 동안 설정에 행을 만들지 않는다.
    static let iCloudSync = false
    /// 홈 화면 위젯 (2026-12-16 켬 — 코드·CI Xcode 빌드에 PpudutWidget 확장 포함.
    /// Swift Playgrounds 빌드에는 확장이 들어가지 않아 설정에 "Mac 빌드 필요"로 보여 준다)
    static let widgets = true
    /// 기록 알림 (UserNotifications, 2026-12-16 켬 — 매일 밤 9시 30분 로컬 알림, 설정에서 켜고 시간 변경)
    static let reminders = true
}
