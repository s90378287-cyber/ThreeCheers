import Foundation

/// 음성 기록 시트의 받아쓰기 초안 (순수 로직, 화면 없음). `DebugSelfTest` 에서 검사한다.
struct VoiceDraft: Equatable {
    /// 한 번에 받아쓰는 최대 시간 (Apple 음성 인식은 한 번에 1분 정도까지)
    static let maxSeconds = 60

    /// 화면에 보여 주고 고칠 수 있는 글
    var text: String = ""
    /// 음성 인식이 처음 알아들은 원문 (사용자가 고쳐도 그대로 둔다)
    var recognized: String = ""

    var trimmed: String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(PraiseEntry.maxContentLength))
    }

    var canSave: Bool { !trimmed.isEmpty }

    /// 인식 결과가 들어오면 글과 원문을 함께 바꾼다
    mutating func receive(_ transcript: String) {
        recognized = transcript
        text = transcript
    }

    /// 저장할 때 원문: 비었으면 nil
    var transcriptForSaving: String? {
        let value = recognized.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    /// 7초 → "0:07", 65초 → "1:05"
    static func elapsedText(_ seconds: Int) -> String {
        let value = max(0, seconds)
        return String(format: "%d:%02d", value / 60, value % 60)
    }

    /// 화면 읽기용: "7초", "1분 5초"
    static func spokenElapsed(_ seconds: Int) -> String {
        let value = max(0, seconds)
        if value < 60 { return String(localized: "\(value)초", bundle: .l10n, locale: L10n.locale) }
        return value % 60 == 0 ? String(localized: "\(value / 60)분", bundle: .l10n, locale: L10n.locale)
            : String(localized: "\(value / 60)분 \(value % 60)초", bundle: .l10n, locale: L10n.locale)
    }
}
