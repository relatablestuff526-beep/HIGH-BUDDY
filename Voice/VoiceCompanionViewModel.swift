import Foundation
import SwiftUI
import Combine

public enum VoiceCompanionState: String, Equatable, Sendable {
    case idle = "Ready to Talk"
    case listening = "Listening..."
    case processing = "Thinking..."
    case speaking = "Speaking..."
    case error = "Voice Unavailable"
}

@MainActor
public final class VoiceCompanionViewModel: ObservableObject {
    @Published public private(set) var state: VoiceCompanionState = .idle
    @Published public var isHandsFreeMode: Bool = false
    @Published public var lastUserTranscript: String = ""
    @Published public var lastBuddyReply: String = ""
    @Published public var lastReplySource: ResponseSource = .onDeviceNLP
    @Published public var errorBanner: String?

    public let recognitionService: SpeechRecognitionService
    public let synthesisService: SpeechSynthesisService
    public let conversationViewModel: ConversationViewModel

    private var cancellables = Set<AnyCancellable>()

    public init(
        recognitionService: SpeechRecognitionService,
        synthesisService: SpeechSynthesisService,
        conversationViewModel: ConversationViewModel
    ) {
        self.recognitionService = recognitionService
        self.synthesisService = synthesisService
        self.conversationViewModel = conversationViewModel
        self.isHandsFreeMode = conversationViewModel.store.settings.handsFreeVoiceEnabled

        bindCallbacks()
    }

    public var activeAudioLevel: CGFloat {
        if recognitionService.isListening { return recognitionService.audioLevel }
        if synthesisService.isSpeaking { return synthesisService.speakingEnergy }
        return 0
    }

    public var companionMood: CompanionMood {
        switch state {
        case .idle: return .happy
        case .listening: return .listening
        case .processing: return .thinking
        case .speaking: return .talking
        case .error: return .supportive
        }
    }

    private func bindCallbacks() {
        recognitionService.onFinalTranscript = { [weak self] transcript in
            guard let self else { return }
            Task { await self.handleRecognizedSpeech(transcript) }
        }

        synthesisService.onSpeechFinished = { [weak self] in
            guard let self else { return }
            if self.state == .speaking {
                self.state = .idle
                self.conversationViewModel.companionState.setMood(.happy)
                if self.isHandsFreeMode {
                    Task {
                        try? await Task.sleep(nanoseconds: 350_000_000)
                        if self.state == .idle && self.isHandsFreeMode {
                            await self.startListening()
                        }
                    }
                }
            }
        }

        AudioSessionManager.shared.onInterruptionBegan = { [weak self] in
            self?.stopAll()
            self?.errorBanner = "Audio paused due to a system interruption (such as a phone call)."
        }

        AudioSessionManager.shared.onInterruptionEnded = { [weak self] _ in
            self?.errorBanner = nil
        }

        recognitionService.$errorMessage
            .compactMap { $0 }
            .sink { [weak self] msg in
                self?.errorBanner = msg
                self?.state = .error
            }
            .store(in: &cancellables)
    }

    public func toggleMicrophone() async {
        // Interrupt Buddy immediately if Buddy is currently speaking
        if synthesisService.isSpeaking {
            synthesisService.stopSpeaking()
        }

        if recognitionService.isListening {
            recognitionService.stopListening(commitTranscript: true)
            if recognitionService.liveTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                state = .idle
            }
        } else {
            await startListening()
        }
    }

    public func startPushToTalk() async {
        if synthesisService.isSpeaking {
            synthesisService.stopSpeaking()
        }
        await startListening(overrideHandsFree: false)
    }

    public func endPushToTalk() {
        if recognitionService.isListening {
            recognitionService.stopListening(commitTranscript: true)
        }
    }

    public func startListening(overrideHandsFree: Bool? = nil) async {
        errorBanner = nil
        state = .listening
        conversationViewModel.companionState.setMood(.listening, customStatus: "Listening...")
        HapticsManager.shared.tap(intensity: 0.5)
        await recognitionService.startListening(handsFree: overrideHandsFree ?? isHandsFreeMode)
        if !recognitionService.isListening {
            state = .error
            errorBanner = recognitionService.errorMessage ?? recognitionService.permissionState.userMessage
        }
    }

    public func stopAll() {
        recognitionService.stopListening(commitTranscript: false)
        synthesisService.stopSpeaking()
        state = .idle
        conversationViewModel.companionState.setMood(.relaxed)
    }

    public func toggleMute() {
        synthesisService.setMuted(!synthesisService.isMuted)
        HapticsManager.shared.selection()
    }

    public func handleRecognizedSpeech(_ transcript: String) async {
        let cleaned = TextSanitizer.sanitizeUserInput(transcript)
        guard !cleaned.isEmpty else {
            state = .idle
            return
        }

        lastUserTranscript = cleaned
        state = .processing
        conversationViewModel.companionState.setMood(.thinking, customStatus: "Thinking...")

        await conversationViewModel.sendMessage(cleaned)

        if let reply = conversationViewModel.activeConversation?.messages.last(where: { $0.role == .assistant }) {
            lastBuddyReply = reply.content
            lastReplySource = reply.source
            state = .speaking
            conversationViewModel.companionState.setMood(.talking, customStatus: "Speaking...")
            synthesisService.speak(
                reply.content,
                voiceIdentifier: conversationViewModel.store.settings.selectedVoiceIdentifier,
                rate: conversationViewModel.store.settings.voiceSpeakingRate
            )
            if synthesisService.isMuted {
                state = .idle
            }
        } else {
            state = .idle
        }
    }
}
