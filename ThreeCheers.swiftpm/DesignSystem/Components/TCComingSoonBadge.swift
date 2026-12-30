import SwiftUI

/// 아직 구현되지 않은 기능에 붙이는 "준비 중" 배지.
struct TCComingSoonBadge: View {
    var text: String = String(localized: "준비 중", bundle: .l10n, locale: L10n.locale)

    var body: some View {
        Text(text)
            .font(TCFont.caption.weight(.semibold))
            .foregroundStyle(TCColor.inkSecondary)
            .padding(.horizontal, TCSpacing.xs)
            .padding(.vertical, TCSpacing.xxs)
            .background(Capsule().fill(TCColor.surfaceMuted))
            .accessibilityLabel("\(text) 기능")
    }
}

/// 화면 상단에 띄우는 안내 배너 (예: 임시 저장 안내).
struct TCNoticeBanner: View {
    let systemImage: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: TCSpacing.xs) {
            Image(systemName: systemImage)
                .foregroundStyle(TCColor.secondaryStrong)
            Text(message)
                .font(TCFont.caption)
                .foregroundStyle(TCColor.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(TCSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: TCRadius.chip, style: .continuous)
                .fill(TCColor.secondarySoft)
        )
        .accessibilityElement(children: .combine)
    }
}
