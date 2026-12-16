import Foundation

/// 기능 켜고 끄기.
/// false 인 기능은 UI에서 비활성 + "준비 중" 으로 표시된다.
/// 실제 구현과 Mac 실기기 검증이 끝난 뒤에만 true 로 바꾼다.
enum FeatureFlags {
    /// 음성 녹음 기록 (AVFoundation, 마이크 권한 필요)
    static let voiceRecording = false
    /// 한국어 음성 인식 (Speech 프레임워크, 권한 필요)
    static let speechRecognition = false
    /// SwiftData 영구 저장 (2026-12-16 켬. CI 시뮬레이터 자체 점검으로 저장·재열기·수정·삭제 확인)
    static let persistentStorage = true
    /// iCloud 동기화 (CloudKit, Apple 개발자 계정 필요)
    static let iCloudSync = false
    /// 홈 화면 위젯 (WidgetKit 확장 타깃 필요)
    static let widgets = false
    /// 기록 알림 (UserNotifications, 2026-12-16 켬 — 매일 밤 9시 30분 로컬 알림, 설정에서 켜고 시간 변경)
    static let reminders = true
}
