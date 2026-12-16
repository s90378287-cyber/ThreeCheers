import Foundation

/// 음성 녹음 서비스 (추후 AVFoundation 으로 구현)
///
/// 구현 시 체크리스트
/// - Swift Playgrounds 앱 설정 > 기능에서 마이크 권한(NSMicrophoneUsageDescription) 추가
/// - AVAudioSession 카테고리 설정 (.record / .playAndRecord)
/// - 녹음 파일은 앱 Documents 폴더에 저장하고 파일 이름만 PraiseEntry.audioFileName 에 기록
/// - 마이크는 시뮬레이터에서 제한적이므로 반드시 실기기에서 검증
protocol VoiceRecordingService {
    /// 마이크 권한 요청. 허용되면 true.
    func requestPermission() async -> Bool
    /// 녹음 시작
    func startRecording() throws
    /// 녹음 종료 후 저장된 파일 URL 반환
    func stopRecording() throws -> URL
    /// 녹음 취소 (파일 삭제)
    func cancelRecording()
}
