import SwiftUI

/// 설정 화면. 아직 구현되지 않은 항목은 비활성 + "준비 중" 으로 표시한다.
struct SettingsView: View {
    @Environment(PraiseStore.self) private var store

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
            ?? "칭찬노트"
    }

    var body: some View {
        NavigationStack {
            Form {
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

                Section("기능") {
                    ComingSoonRow(title: "iCloud 동기화", systemImage: "icloud", isReady: FeatureFlags.iCloudSync)
                    ComingSoonRow(title: "기록 알림", systemImage: "bell", isReady: FeatureFlags.reminders)
                    ComingSoonRow(title: "홈 화면 위젯", systemImage: "square.grid.2x2", isReady: FeatureFlags.widgets)
                    ComingSoonRow(title: "음성 기록", systemImage: "mic", isReady: FeatureFlags.voiceRecording)
                }
            }
            .scrollContentBackground(.hidden)
            .tcScreenBackground()
            .navigationTitle("설정")
        }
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
}
