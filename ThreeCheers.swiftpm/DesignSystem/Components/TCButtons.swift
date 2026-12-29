import SwiftUI

/// 기록 시작용 큰 액션 버튼 (텍스트 기록, 음성 기록).
/// `isComingSoon` 이 true 면 비활성화되고 "준비 중" 배지가 붙는다.
struct TCActionButton: View {
    enum Tone {
        case primary, secondary

        var fill: Color {
            switch self {
            case .primary: return TCColor.accentSoft
            case .secondary: return TCColor.secondarySoft
            }
        }

        var accent: Color {
            switch self {
            case .primary: return TCColor.accent
            case .secondary: return TCColor.secondaryStrong
            }
        }

        /// 카드가 바탕에 묻히지 않도록 두르는 테마 색 테두리
        var border: Color {
            switch self {
            case .primary: return TCColor.accentBorder
            case .secondary: return TCColor.cardBorder
            }
        }
    }

    let title: String
    let subtitle: String
    let systemImage: String
    var tone: Tone = .primary
    var isComingSoon: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: TCSpacing.xs) {
                HStack {
                    Image(systemName: systemImage)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isComingSoon ? TCColor.inkDisabled : tone.accent)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(TCColor.surface))
                    Spacer(minLength: 0)
                    if isComingSoon {
                        TCComingSoonBadge()
                    }
                }
                Text(title)
                    .font(TCFont.headline)
                    .foregroundStyle(isComingSoon ? TCColor.inkSecondary : TCColor.ink)
                Text(subtitle)
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
            .padding(TCSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .fill(isComingSoon ? TCColor.surfaceMuted : tone.fill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .stroke(isComingSoon ? TCColor.cardBorder : tone.border, lineWidth: 1.5)
            )
        }
        .buttonStyle(TCPressableStyle())
        .disabled(isComingSoon)
        .accessibilityHint(isComingSoon ? String(localized: "아직 준비 중인 기능이에요", bundle: .l10n, locale: L10n.locale) : "")
    }
}

/// 넓은 기본 버튼 (저장 등)
struct TCPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TCFont.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: TCRadius.button, style: .continuous)
                    .fill(isEnabled ? TCColor.accent : TCColor.inkDisabled)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// 눌렀을 때 살짝 작아지는 공통 스타일
struct TCPressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
