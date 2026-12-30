import SwiftUI

/// 결산 기간을 앞뒤로 넘기는 막대: ‹ 2026년 ›
struct PeriodNavigator: View {
    let title: String
    let subtitle: String?
    let canGoBack: Bool
    let canGoForward: Bool
    let onBack: () -> Void
    let onForward: () -> Void

    var body: some View {
        HStack(spacing: TCSpacing.sm) {
            arrow("chevron.left", label: String(localized: "이전 기간", bundle: .l10n, locale: L10n.locale), enabled: canGoBack, action: onBack)
                .accessibilityIdentifier("summary.previous")

            VStack(spacing: TCSpacing.xxs) {
                Text(title)
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("summary.periodLabel")

            arrow("chevron.right", label: String(localized: "다음 기간", bundle: .l10n, locale: L10n.locale), enabled: canGoForward, action: onForward)
                .accessibilityIdentifier("summary.next")
        }
    }

    private func arrow(_ systemImage: String, label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(TCFont.headline)
                .foregroundStyle(enabled ? TCColor.accent : TCColor.inkDisabled)
                .frame(width: 44, height: 44)
                .background(Circle().fill(enabled ? TCColor.accentSoft : TCColor.surfaceMuted))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label)
    }
}
