import SwiftUI

/// 설정 화면. 아직 구현되지 않은 기능(iCloud 동기화 등)은 행을 만들지 않는다 — App Store 심사 2.1(미완성) 대비.
struct SettingsView: View {
    @Environment(PraiseStore.self) private var store
    @Environment(ThemeManager.self) private var theme
    @Environment(QuickChipStore.self) private var chipStore
    @Environment(CustomCategoryStore.self) private var categoryStore
    /// 앱 언어 (App Group 에 저장 — 위젯도 같은 값을 읽는다). 바꾸면 ThreeCheersApp 이 화면·위젯·알림을 새로 그린다.

    /// 기록 알림 설정 (기기에 저장되는 실제 예약)
    private var reminder: ReminderSettings { ReminderSettings.shared }

    /// 앱 잠금 (Face ID · 아이폰 암호)
    private var appLock: AppLockManager { AppLockManager.shared }

    private var appLockBinding: Binding<Bool> {
        Binding(
            get: { appLock.isEnabled },
            set: { turnOn in
                if turnOn {
                    Task { await appLock.enable() }
                } else {
                    appLock.disable()
                }
            }
        )
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "-"
        let build = info?["CFBundleVersion"] as? String ?? "-"
        return "\(version) (\(build))"
    }

    /// 앱 이름: 한국어 '뿌듯', 영어 'ThreeCheers' (홈 화면 아이콘 이름은 InfoPlist.xcstrings 의 CFBundleDisplayName)
    private var appName: String {
        String(localized: "뿌듯", bundle: .l10n, locale: L10n.locale)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: TCSpacing.xs) {
                        ForEach(AppTheme.allCases) { option in
                            ThemeSwatchButton(option: option, isSelected: theme.selected == option) {
                                theme.select(option)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.vertical, TCSpacing.xs)
                } header: {
                    Text("테마 색상")
                } footer: {
                    Text("고른 색이 홈·캘린더·결산·설정 화면에 바로 적용돼요.")
                }

                Section {
                    // 어느 언어로 보고 있어도 찾을 수 있게 두 언어를 함께 적는다
                    Picker(selection: Binding(
                        get: { AppLanguageSettings.shared.selected },
                        set: { AppLanguageSettings.shared.select($0) }
                    )) {
                        ForEach(AppLanguage.allCases) { language in
                            Text(verbatim: language.title).tag(language)
                        }
                    } label: {
                        Label {
                            Text(verbatim: "언어 / Language")
                        } icon: {
                            Image(systemName: "globe")
                        }
                        .foregroundStyle(TCColor.ink)
                    }
                    .tint(TCColor.accent)
                    .accessibilityIdentifier("settings.language")
                } footer: {
                    Text("앱 화면과 위젯에 바로 적용돼요. 앱 이름과 권한 안내는 아이폰의 언어 설정을 따라요.")
                }

                Section("앱 정보") {
                    LabeledContent("앱 이름", value: appName)
                    LabeledContent("버전", value: appVersion)
                }

                Section {
                    LabeledContent(
                        "저장 방식",
                        value: store.isPersistent ? String(localized: "기기에 저장", bundle: .l10n, locale: L10n.locale) : String(localized: "임시 저장", bundle: .l10n, locale: L10n.locale)
                    )
                } header: {
                    Text("데이터")
                } footer: {
                    if !store.isPersistent {
                        Text("기기 저장소를 열지 못해 임시로 저장하고 있어요. 앱을 완전히 종료하면 기록이 사라져요.")
                    }
                }

                Section {
                    Toggle(isOn: reminderEnabledBinding) {
                        Label("기록 알림", systemImage: "bell")
                            .foregroundStyle(TCColor.ink)
                    }
                    .tint(TCColor.accent)
                    .accessibilityIdentifier("settings.reminderToggle")

                    if reminder.isEnabled {
                        DatePicker(
                            "알림 시간",
                            selection: reminderTimeBinding,
                            displayedComponents: .hourAndMinute
                        )
                        .accessibilityIdentifier("settings.reminderTime")
                    }

                    if let warning = reminder.warning {
                        Text(warning)
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.secondaryStrong)
                    }

                    // 설정 값이 아니라 알림 센터에 실제로 예약된 알림을 읽어 보여 준다
                    Label(reminderStatusText, systemImage: reminder.scheduledTimeText == nil ? "bell.slash" : "checkmark.circle")
                        .font(TCFont.caption)
                        .foregroundStyle(reminder.scheduledTimeText == nil ? TCColor.inkSecondary : TCColor.accent)
                        // 아이콘 이름이 아니라 문장 전체를 읽게 한다
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(reminderStatusAccessibilityText)
                        .accessibilityIdentifier("settings.reminderStatus")
                } header: {
                    Text("알림")
                } footer: {
                    Text("매일 \(reminder.timeText)에 오늘의 뿌듯을 10초만 되짚어 보는 알림을 보내 드려요. 알림은 이 기기에서만 울려요.")
                }

                Section {
                    // 켜는 것은 Face ID(또는 아이폰 암호) 확인이 끝난 뒤에만 켜진다
                    Toggle(isOn: appLockBinding) {
                        Label("앱 잠금", systemImage: "lock")
                            .foregroundStyle(TCColor.ink)
                    }
                    .tint(TCColor.accent)
                    .disabled(appLock.isAuthenticating)
                    .accessibilityIdentifier("settings.appLockToggle")

                    if let message = appLock.message, !appLock.isLocked {
                        Text(verbatim: message)
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.secondaryStrong)
                            .accessibilityIdentifier("settings.appLockMessage")
                    }
                } header: {
                    Text("보안")
                } footer: {
                    Text("앱을 열 때 Face ID로 잠금을 풀어요. 아이폰 암호로도 열 수 있어요.")
                }

                Section("기능") {
                    NavigationLink {
                        WidgetPreviewScreen()
                    } label: {
                        HStack {
                            Label("홈 화면 위젯", systemImage: "square.grid.2x2")
                                .foregroundStyle(TCColor.ink)
                            Spacer()
                            if !WidgetSnapshotPublisher.isWidgetEmbedded {
                                Text("Mac 빌드 필요")
                                    .font(TCFont.caption)
                                    .foregroundStyle(TCColor.inkSecondary)
                            }
                        }
                    }
                    .accessibilityIdentifier("settings.widget")
                    NavigationLink {
                        QuickChipManageView()
                    } label: {
                        HStack {
                            Label("빠른 뿌듯 칩 관리", systemImage: "square.grid.3x2")
                                .foregroundStyle(TCColor.ink)
                            Spacer()
                            Text("\(chipStore.visibleChips.count)개")
                                .font(TCFont.caption)
                                .foregroundStyle(TCColor.inkSecondary)
                        }
                    }
                    .accessibilityIdentifier("settings.quickChips")
                    NavigationLink {
                        CustomCategoryManageView()
                    } label: {
                        HStack {
                            Label("나만의 카테고리", systemImage: "tag")
                                .foregroundStyle(TCColor.ink)
                            Spacer()
                            Text("\(categoryStore.visibleCategories.count)개")
                                .font(TCFont.caption)
                                .foregroundStyle(TCColor.inkSecondary)
                        }
                    }
                    .accessibilityIdentifier("settings.customCategories")
                }
            }
            .scrollContentBackground(.hidden)
            .tcScreenBackground()
            .navigationTitle("설정")
            .task {
                // 시스템 설정에서 알림 권한을 바꿨을 수 있으니 열 때마다 확인한다.
                await reminder.refreshAuthorization()
                await reminder.refreshScheduled()
            }
        }
    }

    // MARK: - 알림 설정 연결

    private var reminderStatusAccessibilityText: String {
        #if DEBUG
        if reminder.scheduledTimeText == nil, !reminder.diagnostic.isEmpty {
            return reminderStatusText + " [\(reminder.diagnostic)]"
        }
        #endif
        return reminderStatusText
    }

    private var reminderStatusText: String {
        if let scheduled = reminder.scheduledTimeText {
            return String(localized: "매일 \(scheduled)에 알림이 예약되어 있어요", bundle: .l10n, locale: L10n.locale)
        }
        return reminder.isEnabled ? String(localized: "켜져 있지만 아직 예약된 알림이 없어요", bundle: .l10n, locale: L10n.locale) : String(localized: "예약된 알림이 없어요", bundle: .l10n, locale: L10n.locale)
    }

    private var reminderEnabledBinding: Binding<Bool> {
        Binding(
            get: { reminder.isEnabled },
            set: { enabled in
                Task { await reminder.setEnabled(enabled) }
            }
        )
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(
            get: { reminder.timeAsDate() },
            set: { date in
                let components = Calendar.praise.dateComponents([.hour, .minute], from: date)
                Task {
                    await reminder.setTime(
                        hour: components.hour ?? ReminderTime.defaultHour,
                        minute: components.minute ?? ReminderTime.defaultMinute
                    )
                }
            }
        )
    }
}

/// 테마 색 동그라미. 지금 고른 테마에는 체크표시와 진한 테두리가 붙는다.
private struct ThemeSwatchButton: View {
    let option: AppTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: TCSpacing.xs) {
                ZStack {
                    Circle()
                        .fill(option.palette.accentSoft)
                    Circle()
                        .strokeBorder(
                            isSelected ? option.palette.accent : option.palette.accentBorder,
                            lineWidth: isSelected ? 2.5 : 1
                        )
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(option.palette.accent)
                    }
                }
                .frame(width: 44, height: 44)

                Text(option.title)
                    .font(TCFont.caption.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isSelected ? option.palette.accent : TCColor.inkSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, TCSpacing.xxs)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(option.title) 테마")
        .accessibilityValue(isSelected ? String(localized: "선택됨", bundle: .l10n, locale: L10n.locale) : "")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("theme.\(option.rawValue)")
    }
}

#Preview {
    SettingsView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        .environment(ThemeManager.shared)
        .environment(QuickChipStore.shared)
        .environment(CustomCategoryStore.shared)
}
