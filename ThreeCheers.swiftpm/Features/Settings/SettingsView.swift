import SwiftUI

/// 설정 화면. 아직 구현되지 않은 항목은 비활성 + "준비 중" 으로 표시한다.
struct SettingsView: View {
    @Environment(PraiseStore.self) private var store
    @Environment(ThemeManager.self) private var theme
    @Environment(QuickChipStore.self) private var chipStore

    /// 기록 알림 설정 (기기에 저장되는 실제 예약)
    private var reminder: ReminderSettings { ReminderSettings.shared }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "-"
        let build = info?["CFBundleVersion"] as? String ?? "-"
        return "\(version) (\(build))"
    }

    /// Info.plist 의 표시 이름. 앱 이름을 바꾸면 이 화면도 함께 바뀐다.
    private var appName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? "뿌듯"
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
                    Text("고른 색이 홈·캘린더·기록하기·결산 화면에 바로 적용돼요.")
                }

                Section("앱 정보") {
                    LabeledContent("앱 이름", value: appName)
                    LabeledContent("버전", value: appVersion)
                }

                Section {
                    LabeledContent(
                        "저장 방식",
                        value: store.isPersistent ? "기기에 저장" : "임시 저장"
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

                Section("기능") {
                    ComingSoonRow(title: "iCloud 동기화", systemImage: "icloud", isReady: FeatureFlags.iCloudSync)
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
                    ComingSoonRow(title: "음성 기록", systemImage: "mic", isReady: FeatureFlags.voiceRecording)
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
            return "매일 \(scheduled)에 알림이 예약되어 있어요"
        }
        return reminder.isEnabled ? "켜져 있지만 아직 예약된 알림이 없어요" : "예약된 알림이 없어요"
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
        .accessibilityValue(isSelected ? "선택됨" : "")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityIdentifier("theme.\(option.rawValue)")
    }
}

/// 기능 행. 준비되지 않았으면 비활성 + 배지
private struct ComingSoonRow: View {
    let title: String
    let systemImage: String
    let isReady: Bool

    var body: some View {
        HStack {
            Label(title, systemImage: systemImage)
                .foregroundStyle(isReady ? TCColor.ink : TCColor.inkSecondary)
            Spacer()
            if !isReady {
                TCComingSoonBadge()
            }
        }
        .disabled(!isReady)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    SettingsView()
        .environment(PraiseStore(repository: InMemoryPraiseRepository()))
        .environment(ThemeManager.shared)
        .environment(QuickChipStore.shared)
}
