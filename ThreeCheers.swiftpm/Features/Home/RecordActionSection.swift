import SwiftUI

/// 텍스트 기록 / 음성 기록 버튼 묶음.
/// 홈과 기록하기 탭에서 함께 사용한다.
struct RecordActionSection: View {
    let onTextRecord: () -> Void

    var body: some View {
        HStack(spacing: TCSpacing.sm) {
            TCActionButton(
                title: "텍스트 기록",
                subtitle: "글로 오늘의 뿌듯함을 남겨요",
                systemImage: "square.and.pencil",
                tone: .primary,
                action: onTextRecord
            )
            .accessibilityIdentifier("record.text")

            TCActionButton(
                title: "음성 기록",
                subtitle: FeatureFlags.voiceRecording ? "목소리로 뿌듯함을 남겨요" : "곧 목소리로 남길 수 있어요",
                systemImage: "mic",
                tone: .secondary,
                isComingSoon: !FeatureFlags.voiceRecording,
                action: {
                    // TODO: VoiceRecordingService 구현 후 녹음 화면으로 이동
                }
            )
            .accessibilityIdentifier("record.voice")
        }
    }
}
