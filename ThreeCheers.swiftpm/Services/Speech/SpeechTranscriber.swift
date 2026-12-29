import AVFoundation
import Foundation
import Speech

/// 받아쓰기 권한 상태
enum DictationPermission: Equatable {
    case granted
    /// 마이크 권한 거부
    case microphoneDenied
    /// 음성 인식 권한 거부
    case speechDenied
    /// 이 기기·언어에서 음성 인식을 쓸 수 없음
    case unavailable
}

/// 받아쓰기 중 생긴 일
enum DictationEvent: Equatable {
    /// 지금까지 알아들은 글 (부분 결과 포함)
    case text(String)
    /// 받아쓰기가 끝남 (멈춤·시간 초과·인식 완료)
    case finished
    /// 오류 — 사용자에게 보여 줄 문구 (앱 언어)
    case failed(String)
}

/// 실시간 받아쓰기. 앱은 `AppleSpeechTranscriber`, 자동 테스트는 정해진 문장을 흘려보내는
/// `ScriptedTranscriber` (DEBUG) 를 끼운다. 화면(`VoiceRecordSheet`)은 이 프로토콜만 안다.
@MainActor
protocol SpeechTranscribing: AnyObject {
    /// 마이크·음성 인식 권한을 묻는다 (이미 정했으면 바로 결과)
    func requestPermission() async -> DictationPermission
    /// 받아쓰기 시작. 결과는 메인 스레드에서 onEvent 로 온다.
    func start(onEvent: @escaping (DictationEvent) -> Void) throws
    /// 받아쓰기 멈춤 (지금까지 들은 글로 마무리)
    func stop()
    /// 받아쓰기 취소 (결과 버림)
    func cancel()
    /// 이번 받아쓰기를 기기 안에서 처리하는지 (false 면 Apple 서버 인식)
    var isOnDevice: Bool { get }
}

enum DictationFactory {
    /// 실행 환경에 맞는 받아쓰기. DEBUG 에서 `-voiceScript "문장"` 이 있으면 테스트용 받아쓰기.
    @MainActor
    static func make() -> any SpeechTranscribing {
        #if DEBUG
        let defaults = UserDefaults.standard
        if let script = defaults.string(forKey: "voiceScript") {
            return ScriptedTranscriber(script: script, permission: defaults.string(forKey: "voicePermission") == "denied"
                ? .microphoneDenied : .granted)
        }
        if defaults.string(forKey: "voicePermission") == "denied" {
            return ScriptedTranscriber(script: "", permission: .microphoneDenied)
        }
        #endif
        return AppleSpeechTranscriber()
    }
}

enum DictationError: Error {
    case unavailable
}

/// Apple Speech(SFSpeechRecognizer) + AVAudioEngine 실시간 받아쓰기.
/// 인식 언어는 앱 언어를 따른다: 한국어 ko-KR, 영어 en-US (`L10n.speechLocaleIdentifier`, 받아쓰기를 열 때 정한다).
/// 기기 안 인식(requiresOnDeviceRecognition)을 먼저 쓰고, 기기가 지원하지 않거나 기기 인식이
/// 글을 하나도 내지 못하고 실패하면 한 번만 Apple 서버 인식으로 다시 시작한다.
/// 녹음 소리는 파일로 남기지 않는다 (글만 저장).
@MainActor
final class AppleSpeechTranscriber: SpeechTranscribing {
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: L10n.speechLocaleIdentifier))
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var onEvent: ((DictationEvent) -> Void)?
    private var receivedText = false
    private var triedServerFallback = false
    private(set) var isOnDevice = false

    func requestPermission() async -> DictationPermission {
        guard recognizer != nil else { return .unavailable }
        let speech = await withCheckedContinuation { (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speech == .authorized else { return .speechDenied }
        let microphone = await AVAudioApplication.requestRecordPermission()
        return microphone ? .granted : .microphoneDenied
    }

    func start(onEvent: @escaping (DictationEvent) -> Void) throws {
        stopAudio()
        self.onEvent = onEvent
        receivedText = false
        triedServerFallback = false
        try begin(preferOnDevice: true)
    }

    private func begin(preferOnDevice: Bool) throws {
        guard let recognizer, recognizer.isAvailable else { throw DictationError.unavailable }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        isOnDevice = preferOnDevice && recognizer.supportsOnDeviceRecognition
        request.requiresOnDeviceRecognition = isOnDevice
        self.request = request

        let input = audioEngine.inputNode
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0),
                         block: Self.tapBlock(for: request))
        audioEngine.prepare()
        try audioEngine.start()

        task = recognizer.recognitionTask(with: request, resultHandler: Self.resultHandler { [weak self] text, isFinal, failed in
            self?.handle(text: text, isFinal: isFinal, failed: failed)
        })
    }

    private func handle(text: String?, isFinal: Bool, failed: Bool) {
        if let text, !text.isEmpty {
            receivedText = true
            onEvent?(.text(text))
        }
        if failed {
            // 기기 인식이 한 글자도 못 내고 실패하면 서버 인식으로 한 번 더
            if isOnDevice, !receivedText, !triedServerFallback {
                triedServerFallback = true
                stopAudio()
                do {
                    try begin(preferOnDevice: false)
                    return
                } catch {}
            }
            stopAudio()
            onEvent?(receivedText ? .finished : .failed(String(localized: "목소리를 알아듣지 못했어요. 다시 말하거나 글로 써 주세요.", bundle: .l10n, locale: L10n.locale)))
            return
        }
        if isFinal {
            stopAudio()
            onEvent?(.finished)
        }
    }

    func stop() {
        // 들은 소리까지 마무리해서 마지막 결과를 받는다
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        request?.endAudio()
    }

    func cancel() {
        onEvent = nil
        task?.cancel()
        stopAudio()
    }

    private func stopAudio() {
        if audioEngine.isRunning { audioEngine.stop() }
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task = nil
        request = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// 오디오 스레드에서 불린다 — 메인 액터 밖에서 만든다
    nonisolated private static func tapBlock(for request: SFSpeechAudioBufferRecognitionRequest) -> AVAudioNodeTapBlock {
        { buffer, _ in request.append(buffer) }
    }

    /// 인식 스레드에서 불린다 — 메인 스레드로 넘긴다
    nonisolated private static func resultHandler(
        _ forward: @escaping @MainActor (String?, Bool, Bool) -> Void
    ) -> (SFSpeechRecognitionResult?, Error?) -> Void {
        { result, error in
            let text = result?.bestTranscription.formattedString
            let isFinal = result?.isFinal ?? false
            let failed = error != nil && !isFinal
            DispatchQueue.main.async {
                MainActor.assumeIsolated { forward(text, isFinal, failed) }
            }
        }
    }
}

#if DEBUG
/// 자동 테스트용 받아쓰기: 실행 인자 `-voiceScript "문장"` 의 낱말을 0.3초마다 하나씩 흘려보낸다.
/// `-voicePermission denied` 면 권한 거부 화면을 확인한다. 시뮬레이터에는 마이크 소리가 없어서 쓴다.
@MainActor
final class ScriptedTranscriber: SpeechTranscribing {
    private let words: [String]
    private let permission: DictationPermission
    private var feeding: Task<Void, Never>?
    private var onEvent: ((DictationEvent) -> Void)?
    private var spoken: [String] = []
    let isOnDevice = true

    init(script: String, permission: DictationPermission) {
        words = script.split(separator: " ").map(String.init)
        self.permission = permission
    }

    func requestPermission() async -> DictationPermission { permission }

    func start(onEvent: @escaping (DictationEvent) -> Void) throws {
        feeding?.cancel()
        self.onEvent = onEvent
        spoken = []
        let words = self.words
        feeding = Task { [weak self] in
            for word in words {
                try? await Task.sleep(nanoseconds: 300_000_000)
                guard !Task.isCancelled, let self else { return }
                self.spoken.append(word)
                self.onEvent?(.text(self.spoken.joined(separator: " ")))
            }
            guard !Task.isCancelled, let self else { return }
            self.onEvent?(words.isEmpty ? .failed(String(localized: "목소리를 알아듣지 못했어요. 다시 말하거나 글로 써 주세요.", bundle: .l10n, locale: L10n.locale)) : .finished)
        }
    }

    func stop() {
        feeding?.cancel()
        onEvent?(spoken.isEmpty ? .failed(String(localized: "목소리를 알아듣지 못했어요. 다시 말하거나 글로 써 주세요.", bundle: .l10n, locale: L10n.locale)) : .finished)
    }

    func cancel() {
        feeding?.cancel()
        onEvent = nil
    }
}
#endif
