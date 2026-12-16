import SwiftUI

/// 데이터가 없을 때 보여 주는 빈 상태 화면.
/// 가짜 기록 대신 이 컴포넌트를 사용한다.
struct TCEmptyState: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: TCSpacing.sm) {
            Image(systemName: systemImage)
                .font(.system(size: 32, weight: .regular))
                .foregroundStyle(TCColor.accentMid)
                .padding(.bottom, TCSpacing.xxs)
            Text(title)
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            Text(message)
                .font(TCFont.callout)
                .foregroundStyle(TCColor.inkSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, TCSpacing.xl)
        .padding(.horizontal, TCSpacing.md)
        .accessibilityElement(children: .combine)
    }
}
