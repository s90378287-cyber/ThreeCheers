import SwiftUI
import UIKit

/// 음성 기록 시트: 말하면 실시간으로 글자가 적히고, 고친 뒤 카테고리를 골라 저장한다.
/// 저장하는 것은 글(`source: .voice`)과 처음 알아들은 원문뿐이고 녹음 소리는 남기지 않는다.
/// 권한이 없거나 알아듣지 못하면 설정 앱 안내와 함께 글로 쓰기로 바꿀 수 있다.
struct VoiceRecordSheet: View {
    @Environment(PraiseStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private enum Phase: Equatable {
        /// 권한 확인 중
        case preparing
        case listening
        /// 멈춤 — 글을 고치고 저장
        case editing
        case denied(DictationPermission)
    }

    @State private var transcriber: any SpeechTranscribing = DictationFactory.make()
    @State private var phase: Phase = .preparing
    @State private var draft = VoiceDraft()
    @State private var category: PraiseCategory?
    @State private var elapsed = 0
    @State private var clock: Task<Void, Never>?
    @State private var notice: String?
    @FocusState private var isEditorFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: TCSpacing.lg) {
                    if case let .denied(reason) = phase {
                        permissionNotice(reason)
                    } else {
                        micSection
                    }
                    transcriptBox
                    if let notice {
                        Text(notice)
                            .font(TCFont.caption)
                            .foregroundStyle(TCColor.secondaryStrong)
                            .accessibilityIdentifier("voice.notice")
                    }
                    categoryPicker
                }
                .padding(.horizontal, TCSpacing.screenHorizontal)
                .padding(.top, TCSpacing.md)
            }
            .tcScreenBackground()
            .navigationTitle("음성 기록")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        stopClock()
                        transcriber.cancel()
                        dismiss()
                    }
                    .accessibilityIdentifier("voice.cancel")
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button("완료", action: save)
                    .buttonStyle(TCPrimaryButtonStyle())
                    .disabled(!draft.canSave || phase == .listening)
                    .accessibilityHint("받아쓴 글을 음성 기록으로 저장해요")
                    .accessibilityIdentifier("voice.done")
                    .padding(.horizontal, TCSpacing.screenHorizontal)
                    .padding(.vertical, TCSpacing.sm)
                    .background(TCColor.background)
            }
        }
        .accessibilityIdentifier("voice.sheet")
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(draft.canSave)
        .task { await prepare() }
        .onDisappear {
            stopClock()
            transcriber.cancel()
        }
    }

    // MARK: - 하위 뷰

    private var micSection: some View {
        VStack(spacing: TCSpacing.sm) {
            Text(phase == .listening ? String(localized: "듣고 있어요. 편하게 말해 주세요.", bundle: .l10n, locale: L10n.locale) : String(localized: "마이크를 누르면 다시 받아써요.", bundle: .l10n, locale: L10n.locale))
                .font(TCFont.title)
                .foregroundStyle(TCColor.ink)
                .multilineTextAlignment(.center)

            Button(action: toggleListening) {
                ZStack {
                    Circle()
                        .fill(phase == .listening ? TCColor.secondary : TCColor.accent)
                        .frame(width: 96, height: 96)
                    Circle()
                        .stroke(phase == .listening ? TCColor.secondarySoft : TCColor.accentSoft, lineWidth: 10)
                        .frame(width: 112, height: 112)
                    Image(systemName: phase == .listening ? "stop.fill" : "mic.fill")
                        .font(.system(size: 36, weight: .semibold))
                        .foregroundStyle(TCColor.surface)
                }
            }
            .buttonStyle(TCPressableStyle())
            .disabled(phase == .preparing)
            .accessibilityLabel(phase == .listening ? String(localized: "받아쓰기 멈추기", bundle: .l10n, locale: L10n.locale) : String(localized: "받아쓰기 시작", bundle: .l10n, locale: L10n.locale))
            .accessibilityIdentifier("voice.mic")

            Text(VoiceDraft.elapsedText(elapsed))
                .font(TCFont.numberSmall)
                .foregroundStyle(TCColor.ink)
                .monospacedDigit()
                .accessibilityLabel("녹음 시간 \(VoiceDraft.spokenElapsed(elapsed))")
                .accessibilityIdentifier("voice.elapsed")

            Text(transcriber.isOnDevice ? String(localized: "기기 안에서 받아써요 · 최대 1분", bundle: .l10n, locale: L10n.locale) : String(localized: "Apple 음성 인식으로 받아써요 · 최대 1분", bundle: .l10n, locale: L10n.locale))
                .font(TCFont.micro)
                .foregroundStyle(TCColor.inkSecondary)
                .accessibilityIdentifier("voice.engine")
        }
        .frame(maxWidth: .infinity)
    }

    private var transcriptBox: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            Text("받아쓴 글")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            Group {
                if phase == .listening {
                    Text(draft.text.isEmpty ? String(localized: "말하는 내용이 여기에 바로 적혀요", bundle: .l10n, locale: L10n.locale) : draft.text)
                        .font(TCFont.body)
                        .foregroundStyle(draft.text.isEmpty ? TCColor.inkDisabled : TCColor.ink)
                        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                        .accessibilityLabel(draft.text.isEmpty ? String(localized: "아직 받아쓴 글이 없어요", bundle: .l10n, locale: L10n.locale) : draft.text)
                } else {
                    TextEditor(text: $draft.text)
                        .font(TCFont.body)
                        .foregroundStyle(TCColor.ink)
                        .scrollContentBackground(.hidden)
                        .focused($isEditorFocused)
                        .frame(minHeight: 120)
                        .accessibilityLabel("받아쓴 글, 고칠 수 있어요")
                        .onChange(of: draft.text) { _, newValue in
                            if newValue.count > PraiseEntry.maxContentLength {
                                draft.text = String(newValue.prefix(PraiseEntry.maxContentLength))
                            }
                        }
                }
            }
            .accessibilityIdentifier("voice.transcript")
            .padding(TCSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .fill(TCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                    .stroke(phase == .listening ? TCColor.accentMid : TCColor.divider, lineWidth: 1)
            )

            if phase != .listening {
                Button {
                    switchToTyping()
                } label: {
                    Label("글로 쓰기", systemImage: "keyboard")
                        .font(TCFont.callout)
                        .foregroundStyle(TCColor.accent)
                }
                .accessibilityHint("받아쓰기 대신 키보드로 써요")
                .accessibilityIdentifier("voice.toText")
            }
        }
    }

    private func permissionNotice(_ reason: DictationPermission) -> some View {
        VStack(alignment: .leading, spacing: TCSpacing.sm) {
            Label(permissionTitle(reason), systemImage: "mic.slash")
                .font(TCFont.headline)
                .foregroundStyle(TCColor.ink)
            Text(permissionMessage(reason))
                .font(TCFont.callout)
                .foregroundStyle(TCColor.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if reason != .unavailable {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label("설정 앱 열기", systemImage: "gearshape")
                }
                .buttonStyle(TCPrimaryButtonStyle())
                .accessibilityIdentifier("voice.openSettings")
            }
        }
        .padding(TCSpacing.md)
        .background(
            RoundedRectangle(cornerRadius: TCRadius.card, style: .continuous)
                .fill(TCColor.secondarySoft)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("voice.permission")
    }

    private func permissionTitle(_ reason: DictationPermission) -> String {
        switch reason {
        case .microphoneDenied: return String(localized: "마이크 권한이 꺼져 있어요", bundle: .l10n, locale: L10n.locale)
        case .speechDenied: return String(localized: "음성 인식 권한이 꺼져 있어요", bundle: .l10n, locale: L10n.locale)
        case .unavailable: return String(localized: "지금은 음성 인식을 쓸 수 없어요", bundle: .l10n, locale: L10n.locale)
        case .granted: return ""
        }
    }

    private func permissionMessage(_ reason: DictationPermission) -> String {
        switch reason {
        case .microphoneDenied, .speechDenied:
            return String(localized: "설정 앱 > 뿌듯에서 마이크와 음성 인식을 허용하면 말로 기록할 수 있어요. 지금은 아래에 글로 써도 돼요.", bundle: .l10n, locale: L10n.locale)
        case .unavailable:
            return String(localized: "이 기기에서 한국어 음성 인식을 쓸 수 없어요. 아래에 글로 써 주세요.", bundle: .l10n, locale: L10n.locale)
        case .granted:
            return ""
        }
    }

    private var categoryPicker: some View {
        VStack(alignment: .leading, spacing: TCSpacing.xs) {
            HStack {
                Text("카테고리")
                    .font(TCFont.headline)
                    .foregroundStyle(TCColor.ink)
                Text("선택")
                    .font(TCFont.caption)
                    .foregroundStyle(TCColor.inkSecondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: TCSpacing.xs) {
                    ForEach(PraiseCategory.allCases) { item in
                        Button {
                            category = (category == item) ? nil : item
                        } label: {
                            CategoryChip(category: item, isSelected: category == item)
                        }
                        .buttonStyle(TCPressableStyle())
                        .accessibilityAddTraits(category == item ? .isSelected : [])
                        .accessibilityIdentifier("voice.category.\(item.rawValue)")
                    }
                }
                .padding(.vertical, TCSpacing.xxs)
            }
        }
    }

    // MARK: - 동작

    private func prepare() async {
        let permission = await transcriber.requestPermission()
        guard permission == .granted else {
            phase = .denied(permission)
            return
        }
        startListening()
    }

    private func toggleListening() {
        if phase == .listening {
            transcriber.stop()
        } else {
            startListening()
        }
    }

    private func startListening() {
        notice = nil
        draft = VoiceDraft()
        elapsed = 0
        do {
            try transcriber.start { event in
                switch event {
                case .text(let text):
                    draft.receive(text)
                case .finished:
                    finishListening()
                case .failed(let message):
                    notice = message
                    finishListening()
                }
            }
            phase = .listening
            startClock()
        } catch {
            notice = String(localized: "받아쓰기를 시작하지 못했어요. 글로 써 주세요.", bundle: .l10n, locale: L10n.locale)
            phase = .editing
        }
    }

    private func finishListening() {
        stopClock()
        if phase == .listening { phase = .editing }
    }

    private func switchToTyping() {
        stopClock()
        transcriber.cancel()
        if case .denied = phase {} else { phase = .editing }
        isEditorFocused = true
    }

    private func startClock() {
        stopClock()
        clock = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
                elapsed += 1
                if elapsed >= VoiceDraft.maxSeconds {
                    transcriber.stop()
                    return
                }
            }
        }
    }

    private func stopClock() {
        clock?.cancel()
        clock = nil
    }

    private func save() {
        // 알아들은 글이 하나도 없이 키보드로만 쓴 글은 텍스트 기록으로 저장한다
        let transcript = draft.transcriptForSaving
        if store.add(content: draft.trimmed, category: category, source: transcript == nil ? .text : .voice,
                     transcript: transcript) {
            dismiss()
        }
    }
}
