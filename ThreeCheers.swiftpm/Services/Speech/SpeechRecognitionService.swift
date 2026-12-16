import Foundation

/// 음성 인식 서비스 (추후 Speech 프레임워크로 구현)
///
/// 구현 시 체크리스트
/// - Swift Playgrounds 앱 설정 > 기능에서 음성 인식 권한(NSSpeechRecognitionUsageDescription) 추가
/// - SFSpeechRecognizer(locale: Locale(identifier: "ko-KR"))
/// - 가능하면 온디바이스 인식(requiresOnDeviceRecognition) 우선 검토 (개인 기록 보호)
/// - 인식 결과는 사용자가 확인·수정한 뒤 저장
protocol SpeechRecognitionService {
    func requestPermission() async -> Bool
    func transcribe(audioURL: URL, locale: Locale) async throws -> String
}
