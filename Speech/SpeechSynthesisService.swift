import Foundation
import AVFoundation

/// Native Apple AVSpeechSynthesizer service supporting selectable voices, adjustable rate,
/// instant interruption, and live speaking-energy animation pulses.
@MainActor
public final class SpeechSynthesisService: NSObject, ObservableObject {
    @Published public private(set) var isSpeaking: Bool = false
    @Published public private(set) var isMuted: Bool = false
    @Published public private(set) var speakingEnergy: CGFloat = 0.0
    @Published public private(set) var currentSpokenText: String = ""

    public var onSpeechFinished: (() -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private var pulseTask: Task<Void, Never>?

    public override init() {
        super.init()
        synthesizer.delegate = self
    }

    public static func availableEnglishVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .sorted { lhs, rhs in
                if lhs.quality != rhs.quality {
                    return lhs.quality.rawValue > rhs.quality.rawValue
                }
                return lhs.name < rhs.name
            }
    }

    public func setMuted(_ muted: Bool) {
        isMuted = muted
        if muted && isSpeaking {
            stopSpeaking()
        }
    }

    public func speak(_ text: String, voiceIdentifier: String = "", rate: Float = 0.49) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        if isMuted {
            onSpeechFinished?()
            return
        }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        try? AudioSessionManager.shared.configureForVoiceConversation()

        let utterance = AVSpeechUtterance(string: cleaned)
        if !voiceIdentifier.isEmpty, let chosen = AVSpeechSynthesisVoice(identifier: voiceIdentifier) {
            utterance.voice = chosen
        } else {
            utterance.voice = AVSpeechSynthesisVoice(language: Locale.current.identifier) ?? AVSpeechSynthesisVoice(language: "en-US")
        }
        utterance.rate = min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utterance.pitchMultiplier = 1.02
        utterance.preUtteranceDelay = 0.05

        currentSpokenText = cleaned
        isSpeaking = true
        startEnergyPulse()
        synthesizer.speak(utterance)
    }

    public func stopSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        stopEnergyPulse()
        isSpeaking = false
    }

    private func startEnergyPulse() {
        pulseTask?.cancel()
        pulseTask = Task { [weak self] in
            while !Task.isCancelled {
                await MainActor.run {
                    self?.speakingEnergy = CGFloat.random(in: 0.28...0.85)
                }
                try? await Task.sleep(nanoseconds: 110_000_000)
            }
        }
    }

    private func stopEnergyPulse() {
        pulseTask?.cancel()
        pulseTask = nil
        speakingEnergy = 0
    }
}

extension SpeechSynthesisService: AVSpeechSynthesizerDelegate {
    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = true
        }
    }

    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.stopEnergyPulse()
            self.isSpeaking = false
            self.onSpeechFinished?()
        }
    }

    nonisolated public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.stopEnergyPulse()
            self.isSpeaking = false
        }
    }
}
