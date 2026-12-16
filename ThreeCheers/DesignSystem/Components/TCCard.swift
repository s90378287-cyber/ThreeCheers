import SwiftUI

/// 둥근 모서리 카드 컨테이너.
struct TCCard<Content: View>: View {
    var background: Color = TCColor.surface
    var padding: CGFloat = TCSpacing.md
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .stroke(TCColor.divider, lineWidth: 1)
            )
            .shadow(color: TCColor.shadow, radius: 12, x: 0, y: 4)
    }
}

/// 화면 공통 배경을 깔아 주는 modifier.
struct TCScreenBackground: ViewModifier {
    func body(content: Content) -> some View {
        content.background(TCColor.background.ignoresSafeArea())
    }
}

extension View {
    func tcScreenBackground() -> some View {
        modifier(TCScreenBackground())
    }
}
