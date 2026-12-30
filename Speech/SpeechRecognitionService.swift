import Foundation
import Speech
import AVFoundation

public enum SpeechPermissionState: Equatable, Sendable {
    case unknown
    case authorized
    case microphoneDenied
    case speechDenied
    case recognizerUnavailable

    public var isReady: Bool { self == .authorized }

    public var userMessage: String {
        switch self {
        case .unknown:
            return "Tap the microphone to enable Voice Mode."
        case .authorized:
            return "Microphone & Speech Recognition ready."
        case .microphoneDenied:
            return "Microphone access is turned off. Enable it in iOS Settings -> HIGH BUDDY to talk with Voice Mode."
        case .speechDenied:
            return "Speech Recognition permission is turned off. Enable it in iOS Settings -> HIGH BUDDY."
        case .recognizerUnavailable:
            return "Speech recognition is temporarily unavailable on this device or locale. You can still use Text Chat anytime."
        }
    }
}

/// Native Apple Speech framework + AVAudioEngine live speech recognizer.
/// Never records or stores audio files; audio buffers exist strictly in memory during active listening.
@MainActor
public final class SpeechRecognitionService: ObservableObject {
    @Published public private(set) var permissionState: SpeechPermissionState = .unknown
    @Published public private(set) var isListening: Bool = false
    @Published public private(set) var liveTranscript: String = ""
    @Published public private(set) var audioLevel: CGFloat = 0.0
    @Published public private(set) var errorMessage: String?

    public var onFinalTranscript: ((String) -> Void)?

    private let speechRecognizer: SFSpeechRecognizer?
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let vadMonitor = VoiceActivityMonitor()
    private var silenceTimerTask: Task<Void, Never>?
    private var hasDetectedSpeechInTurn = false
    private var handsFreeAutoCommit = false

    public init(locale: Locale = Locale(identifier: "en-US")) {
        self.speechRecognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer()
    }

    public func checkPermissions() -> SpeechPermissionState {
        guard let speechRecognizer, speechRecognizer.isAvailable else {
            permissionState = .recognizerUnavailable
            return .recognizerUnavailable
        }

        let speechStatus = SFSpeechRecognizer.authorizationStatus()
        let micPermission = AVAudioApplication.shared.recordPermission

        if micPermission == .denied {
            permissionState = .microphoneDenied
            return .microphoneDenied
        }
        if speechStatus == .denied || speechStatus == .restricted {
            permissionState = .speechDenied
            return .speechDenied
        }
        if speechStatus == .authorized && micPermission == .granted {
            permissionState = .authorized
            return .authorized
        }
        permissionState = .unknown
        return .unknown
    }

    public func requestPermissions() async -> SpeechPermissionState {
        guard let speechRecognizer, speechRecognizer.isAvailable else {
            permissionState = .recognizerUnavailable
            return .recognizerUnavailable
        }

        let micGranted = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        guard micGranted else {
            permissionState = .microphoneDenied
            return .microphoneDenied
        }

        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        switch speechStatus {
        case .authorized:
            permissionState = .authorized
        case .denied, .restricted:
            permissionState = .speechDenied
        default:
            permissionState = .unknown
        }
        return permissionState
    }

    public func startListening(handsFree: Bool) async {
        errorMessage = nil
        handsFreeAutoCommit = handsFree
        hasDetectedSpeechInTurn = false

        let status = await requestPermissions()
        guard status == .authorized else {
            errorMessage = status.userMessage
            return
        }

        guard let speechRecognizer, speechRecognizer.isAvailable else {
            permissionState = .recognizerUnavailable
            errorMessage = SpeechPermissionState.recognizerUnavailable.userMessage
            return
        }

        stopListening(commitTranscript: false)

        do {
            try AudioSessionManager.shared.configureForVoiceConversation()

            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if speechRecognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            self.recognitionRequest = request

            let inputNode = audioEngine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            guard recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0 else {
                errorMessage = "Audio input hardware is unavailable on this device."
                return
            }

            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self, weak request] buffer, _ in
                request?.append(buffer)
                let rms = VoiceActivityMonitor.normalizedRMS(from: buffer)
                Task { @MainActor [weak self] in
                    guard let self, self.isListening else { return }
                    self.audioLevel = CGFloat(rms)
                    if self.vadMonitor.isSpeechDetected(level: rms) {
                        self.hasDetectedSpeechInTurn = true
                        if self.handsFreeAutoCommit {
                            self.resetSilenceTimer()
                        }
                    }
                }
            }

            audioEngine.prepare()
            try audioEngine.start()
            isListening = true
            liveTranscript = ""

            recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if let result {
                        let transcript = result.bestTranscription.formattedString
                        self.liveTranscript = transcript
                        if !transcript.isEmpty {
                            self.hasDetectedSpeechInTurn = true
                            if self.handsFreeAutoCommit {
                                self.resetSilenceTimer()
                            }
                        }
                        if result.isFinal {
                            let finalCopy = transcript
                            self.stopListening(commitTranscript: false)
                            if !finalCopy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                self.onFinalTranscript?(finalCopy)
                            }
                        }
                    }
                    if let error, self.isListening {
                        let nsErr = error as NSError
                        // Ignore benign cancellation codes
                        if nsErr.code != 216 && nsErr.code != 1110 {
                            self.errorMessage = "Speech recognition paused: \(error.localizedDescription)"
                        }
                        self.stopListening(commitTranscript: false)
                    }
                }
            }
        } catch {
            errorMessage = "Couldn't start microphone listening: \(error.localizedDescription)"
            stopListening(commitTranscript: false)
        }
    }

    public func stopListening(commitTranscript: Bool) {
        silenceTimerTask?.cancel()
        silenceTimerTask = nil

        let captured = liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines)

        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil

        isListening = false
        audioLevel = 0

        if commitTranscript && !captured.isEmpty {
            onFinalTranscript?(captured)
        }
    }

    private func resetSilenceTimer() {
        silenceTimerTask?.cancel()
        silenceTimerTask = Task { [weak self] in
            let nanos = UInt64((self?.vadMonitor.silenceDurationSeconds ?? 1.65) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanos)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self, self.isListening, self.hasDetectedSpeechInTurn else { return }
                self.stopListening(commitTranscript: true)
            }
        }
    }
}
