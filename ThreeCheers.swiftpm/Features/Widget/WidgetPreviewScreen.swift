import SwiftUI

/// 설정 > 홈 화면 위젯: 위젯 종류별(작은 · 중간 · 잠금 화면) 미리보기, '위젯 편집' 안내, 추가 방법.
/// 미리보기는 실제 위젯과 같은 화면(`PpudutWidgetViews.swift`)에 지금 기록과 지금 테마를 넣어 그린다.
struct WidgetPreviewScreen: View {
    @Environment(PraiseStore.self) private var store
    @Environment(QuickChipStore.self) private var chipStore

    var body: some View {
        let theme = ThemeManager.shared.selected
        let snapshot = WidgetSnapshot.make(entries: store.entries, themeRaw: theme.rawValue,
                                           flower: PraiseGarden.seededFlower(for: .now), calendar: store.calendar)
        let embedded = WidgetSnapshotPublisher.isWidgetEmbedded
        ScrollView {
            VStack(alignment: .leading, spacing: TCSpacing.lg) {
                Text("홈 화면과 잠금 화면에서 오늘의 뿌듯과 이번 달 정원을 바로 볼 수 있어요. 위젯을 누르면 앱이 열려요.")
                    .font(TCFont.body)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)

                editHint

                section(title: String(localized: "작은 크기", bundle: .l10n, locale: L10n.locale), identifier: "widget.section.small") {
                    preview(name: String(localized: "오늘의 뿌듯", bundle: .l10n, locale: L10n.locale), note: String(localized: "누르면 바로 쓰기", bundle: .l10n, locale: L10n.locale), width: 158, identifier: "widget.preview.small") {
                        PpudutTodaySmallView(snapshot: snapshot, theme: theme)
                    }
                    preview(name: String(localized: "이달의 꽃", bundle: .l10n, locale: L10n.locale), note: String(localized: "누르면 이달의 정원", bundle: .l10n, locale: L10n.locale), width: 158, identifier: "widget.preview.gardenSmall") {
                        PpudutGardenSmallView(snapshot: snapshot, theme: theme)
                    }
                }

                section(title: String(localized: "중간 크기", bundle: .l10n, locale: L10n.locale), identifier: "widget.section.medium") {
                    preview(name: String(localized: "오늘의 기록 3줄", bundle: .l10n, locale: L10n.locale), note: String(localized: "+ 쓰기 · 누르면 바로 쓰기", bundle: .l10n, locale: L10n.locale), width: 338, identifier: "widget.preview.todayLines") {
                        PpudutTodayLinesView(snapshot: snapshot, theme: theme)
                    }
                    preview(name: String(localized: "빠른 뿌듯", bundle: .l10n, locale: L10n.locale), note: String(localized: "칩을 누르면 앱을 열지 않고 바로 저장", bundle: .l10n, locale: L10n.locale), width: 338, identifier: "widget.preview.quick") {
                        PpudutQuickWidgetView(snapshot: snapshot, theme: theme,
                                              chips: WidgetChipDefaults.chips(WidgetChipDefaults.ids, available: chipStore.visibleChips)) { chip in
                            PpudutChipLabel(chip: chip, theme: theme)
                        }
                    }
                    preview(name: String(localized: "이달의 정원", bundle: .l10n, locale: L10n.locale), note: String(localized: "누르면 이달의 정원", bundle: .l10n, locale: L10n.locale), width: 338, identifier: "widget.preview.medium") {
                        PpudutGardenMediumView(snapshot: snapshot, theme: theme)
                    }
                }

                section(title: String(localized: "잠금 화면", bundle: .l10n, locale: L10n.locale), identifier: "widget.section.lock") {
                    lockPreview(name: String(localized: "원형", bundle: .l10n, locale: L10n.locale), width: 76, height: 76, identifier: "widget.preview.lockCircular") {
                        PpudutLockCircularView(snapshot: snapshot)
                            .frame(width: 64, height: 64)
                            .background(Circle().fill(.white.opacity(0.16)))
                    }
                    lockPreview(name: String(localized: "사각형", bundle: .l10n, locale: L10n.locale), width: 186, height: 76, identifier: "widget.preview.lockRectangular") {
                        PpudutLockRectangularView(snapshot: snapshot)
                            .frame(width: 168, height: 64)
                    }
                }

                TCCard {
                    VStack(alignment: .leading, spacing: TCSpacing.xs) {
                        Label(embedded ? String(localized: "위젯을 추가할 수 있어요", bundle: .l10n, locale: L10n.locale) : String(localized: "이 빌드에는 위젯이 없어요", bundle: .l10n, locale: L10n.locale),
                              systemImage: embedded ? "checkmark.circle" : "desktopcomputer")
                            .font(TCFont.headline)
                            .foregroundStyle(TCColor.ink)
                        Text(embedded
                             ? String(localized: "홈 화면 빈 곳을 길게 누르고 왼쪽 위 + 버튼을 눌러 '뿌듯'을 찾아 추가해요. 잠금 화면은 잠금 화면을 길게 누르고 '사용자화'에서 추가해요.", bundle: .l10n, locale: L10n.locale)
                             : "Swift Playgrounds 로 만든 앱에는 위젯 확장이 들어가지 않아요. 위젯은 Mac 의 Xcode 로 빌드하고 App Group(group.com.ppudut.app)을 켠 앱에서 홈 화면에 추가할 수 있어요. 위 그림은 실제 위젯과 같은 화면의 미리보기예요.")
                            .font(TCFont.callout)
                            .foregroundStyle(TCColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("widget.status")

                diagnostics
            }
            .padding(.horizontal, TCSpacing.screenHorizontal)
            .padding(.vertical, TCSpacing.md)
        }
        .tcScreenBackground()
        .navigationTitle("홈 화면 위젯")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 실기기 진단 (위젯이 앱과 다른 언어·개수로 보일 때 원인 찾기용, 작게).
    /// App Group 폴더가 열리는지, 앱이 요약을 남겼는지, 앱 언어, 저장된 요약의 오늘 개수.
    /// 개발자용 값이라 번역하지 않는다(`Text(verbatim:)`).
    private var diagnostics: some View {
        let groupOK = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID) != nil
        let saved = WidgetSnapshot.load()
        let lines = [
            "lastResult: \(WidgetSnapshotPublisher.lastResult)",
            "App Group \(WidgetSnapshot.appGroupID) container: \(groupOK ? "OK" : "nil")",
            "language: \(AppLanguage.selected.rawValue) / L10n.code \(L10n.code)",
            "saved todayCount: \(saved.map { String($0.todayCount) } ?? "nil") · languageCode: \(saved?.languageCode ?? "nil")",
        ]
        return VStack(alignment: .leading, spacing: 2) {
            ForEach(lines, id: \.self) { line in
                Text(verbatim: line)
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .textSelection(.enabled)
        .padding(.horizontal, TCSpacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("widget.diagnostics")
    }

    /// '위젯 편집' 안내: 색상 · 빠른 칩 · 누를 때 열릴 화면
    private var editHint: some View {
        TCCard {
            VStack(alignment: .leading, spacing: TCSpacing.xs) {
                Label("위젯 편집", systemImage: "slider.horizontal.3")
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Text("홈 화면에서 위젯을 길게 눌러 '위젯 편집'을 누르면 색상과 빠른 칩을 바꿀 수 있어요.")
                    .font(TCFont.callout)
                    .foregroundStyle(TCColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 4) {
                    hintRow("paintpalette", String(localized: "위젯 테마: \(WidgetThemeChoice.allCases.map(\.title).joined(separator: " · "))", bundle: .l10n, locale: L10n.locale))
                    hintRow("square.grid.3x1.below.line.grid.1x2", String(localized: "빠른 칩 1 · 2 · 3번: 기본 칩과 직접 만든 칩 \(chipStore.visibleChips.count)가지 중에서", bundle: .l10n, locale: L10n.locale))
                    hintRow("hand.tap", String(localized: "누를 때 열릴 화면: \(WidgetTapTarget.allCases.map(\.title).joined(separator: " · "))", bundle: .l10n, locale: L10n.locale))
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("widget.editHint")
    }

    private func hintRow(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: TCSpacing.xs) {
            Image(systemName: symbol)
                .font(TCFont.caption)
                .foregroundStyle(TCColor.accent)
                .frame(width: 18)
            Text(text)
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func section<Content: View>(title: String, identifier: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text(title)
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(identifier)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: TCSpacing.md) {
                    content()
                }
                .padding(.vertical, TCSpacing.xs)
                .padding(.horizontal, 2)
            }
        }
    }

    /// 홈 화면 위젯 한 개 미리보기 (누를 수 없는 그림)
    private func preview<Content: View>(name: String, note: String, width: CGFloat, identifier: String,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            content()
                .padding(14)
                .frame(width: width, height: 158)
                .background(PpudutWidgetBackground(theme: ThemeManager.shared.selected))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(TCColor.divider, lineWidth: 1))
                .shadow(color: TCColor.shadow, radius: 10, x: 0, y: 4)
                .allowsHitTesting(false)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(identifier)
            Text(name)
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            Text(note)
                .font(TCFont.caption)
                .foregroundStyle(TCColor.inkSecondary)
        }
        .frame(width: width, alignment: .leading)
    }

    /// 잠금 화면 위젯 미리보기: 어두운 잠금 화면 위에 시스템처럼 한 가지 색으로
    private func lockPreview<Content: View>(name: String, width: CGFloat, height: CGFloat, identifier: String,
                                            @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            content()
                .environment(\.colorScheme, .dark)
                .frame(width: width, height: height)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(LinearGradient(colors: [TCColor.ink, TCColor.accent.opacity(0.85)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                )
                .grayscale(1)
                .allowsHitTesting(false)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(identifier)
            Text(name)
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
        }
    }
}
