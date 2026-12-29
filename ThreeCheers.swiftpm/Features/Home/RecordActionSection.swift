import SwiftUI

/// 텍스트 기록 / 음성 기록 버튼 묶음.
/// 홈에서 사용한다.
struct RecordActionSection: View {
    let onTextRecord: () -> Void
    let onVoiceRecord: () -> Void

    var body: some View {
        HStack(spacing: TCSpacing.sm) {
            TCActionButton(
                title: String(localized: "텍스트 기록", bundle: .l10n, locale: L10n.locale),
                subtitle: String(localized: "글로 오늘의 뿌듯함을 남겨요", bundle: .l10n, locale: L10n.locale),
                systemImage: "square.and.pencil",
                tone: .primary,
                action: onTextRecord
            )
            .accessibilityIdentifier("record.text")

            TCActionButton(
                title: String(localized: "음성 기록", bundle: .l10n, locale: L10n.locale),
                subtitle: FeatureFlags.voiceRecording ? String(localized: "말하면 글자로 바로 적어 드려요", bundle: .l10n, locale: L10n.locale) : String(localized: "곧 목소리로 남길 수 있어요", bundle: .l10n, locale: L10n.locale),
                systemImage: "mic",
                tone: .secondary,
                isComingSoon: !FeatureFlags.voiceRecording,
                action: onVoiceRecord
            )
            .accessibilityIdentifier("record.voice")
        }
    }
}
