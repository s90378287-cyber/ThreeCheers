import SwiftUI

/// 앱 잠금 화면. 앱 잠금이 켜져 있고 잠겨 있을 때 `LockWindowPresenter` 가 맨 위 창에 띄운다
/// (열려 있던 시트까지 모두 덮는다).
///
/// 버튼 문구는 기기에 따라 'Face ID로 열기' · 'Touch ID로 열기' · '아이폰 암호로 열기'.
/// 식별자 `lock.screen` · `lock.unlockButton` (UI 테스트가 찾는다).
struct LockScreenView: View {
    private var lock: AppLockManager { AppLockManager.shared }

    var body: some View {
        let method = lock.method
        VStack(spacing: TCSpacing.md) {
            Spacer()

            Image(systemName: method.systemImage)
                .font(.system(size: 44, weight: .regular))
                .foregroundStyle(TCColor.accent)
                .frame(width: 96, height: 96)
                .background(
                    RoundedRectangle(cornerRadius: TCRadius.card + 8, style: .continuous)
                        .fill(TCColor.accentSoft)
                )
                .accessibilityHidden(true)

            VStack(spacing: TCSpacing.xs) {
                Text("뿌듯")
                    .font(TCFont.display)
                    .foregroundStyle(TCColor.ink)
                Text("잠겨 있어요")
                    .font(TCFont.title)
                    .foregroundStyle(TCColor.ink)
                Text(verbatim: method.prompt)
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.inkSecondary)
            }
            .multilineTextAlignment(.center)

            Spacer()

            VStack(spacing: TCSpacing.sm) {
                if let message = lock.message {
                    Text(verbatim: message)
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.secondaryStrong)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("lock.message")
                }

                Button {
                    Task { await lock.unlock() }
                } label: {
                    Label {
                        Text(verbatim: method.unlockTitle)
                    } icon: {
                        Image(systemName: method.systemImage)
                    }
                }
                .buttonStyle(TCPrimaryButtonStyle())
                .disabled(lock.isAuthenticating)
                .accessibilityIdentifier("lock.unlockButton")

                Text("설정 > 보안 > 앱 잠금에서 끌 수 있어요")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, TCSpacing.lg)
        }
        .padding(.horizontal, TCSpacing.screenHorizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(TCColor.background.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("lock.screen")
        // 자동 확인 창은 ThreeCheersApp 이 앱이 앞으로 나올 때(.active) 띄운다 — 이 화면은 따로 만든 창에 있어
        // scenePhase 를 믿을 수 없다.
    }
}

#Preview {
    LockScreenView()
}
