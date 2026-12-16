import SwiftUI

/// 설정 > 홈 화면 위젯: 위젯 두 크기의 미리보기와 추가 방법.
/// 미리보기는 실제 위젯과 같은 화면(`PpudutSmallWidgetView` · `PpudutMediumWidgetView`)에 지금 기록을 넣어 그린다.
struct WidgetPreviewScreen: View {
    @Environment(PraiseStore.self) private var store

    var body: some View {
        let snapshot = WidgetSnapshot.make(entries: store.entries, themeRaw: ThemeManager.shared.selected.rawValue,
                                           calendar: store.calendar)
        let embedded = WidgetSnapshotPublisher.isWidgetEmbedded
        ScrollView {
            VStack(alignment: .leading, spacing: TCSpacing.lg) {
                Text("홈 화면에서 오늘의 뿌듯과 이번 달 정원을 바로 볼 수 있어요. 위젯을 누르면 앱이 열려요.")
                    .font(TCFont.body)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: TCSpacing.xs) {
                    Text("작은 크기 · 누르면 홈")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                    widgetFrame(width: 158) { PpudutSmallWidgetView(snapshot: snapshot) }
                        .accessibilityIdentifier("widget.preview.small")
                }

                VStack(alignment: .leading, spacing: TCSpacing.xs) {
                    Text("중간 크기 · 누르면 결산")
                        .font(TCFont.caption)
                        .foregroundStyle(TCColor.inkSecondary)
                    widgetFrame(width: 338) { PpudutMediumWidgetView(snapshot: snapshot) }
                        .accessibilityIdentifier("widget.preview.medium")
                }

                TCCard {
                    VStack(alignment: .leading, spacing: TCSpacing.xs) {
                        Label(embedded ? "위젯을 추가할 수 있어요" : "이 빌드에는 위젯이 없어요",
                              systemImage: embedded ? "checkmark.circle" : "desktopcomputer")
                            .font(TCFont.headline)
                            .foregroundStyle(TCColor.ink)
                        Text(embedded
                             ? "홈 화면 빈 곳을 길게 누르고 왼쪽 위 + 버튼을 눌러 '뿌듯'을 찾아 추가해요."
                             : "Swift Playgrounds 로 만든 앱에는 위젯 확장이 들어가지 않아요. 위젯은 Mac 의 Xcode 로 빌드하고 App Group(group.com.ppudut.app)을 켠 앱에서 홈 화면에 추가할 수 있어요. 위 그림은 실제 위젯과 같은 화면의 미리보기예요.")
                            .font(TCFont.callout)
                            .foregroundStyle(TCColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("widget.status")
            }
            .padding(.horizontal, TCSpacing.screenHorizontal)
            .padding(.vertical, TCSpacing.md)
        }
        .tcScreenBackground()
        .navigationTitle("홈 화면 위젯")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func widgetFrame<Content: View>(width: CGFloat, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .frame(width: width, height: 158)
            .background(PpudutWidgetBackground())
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(TCColor.divider, lineWidth: 1))
            .shadow(color: TCColor.shadow, radius: 10, x: 0, y: 4)
    }
}
