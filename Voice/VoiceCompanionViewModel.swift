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
    @Published public var lastReplySource: ResponseSource = .localLLM
    @Published public var errorBanner: String?

    public let recognitionService: SpeechRecognitionService
    public let synthesisService: SpeechSynthesisService
    public let conversationViewModel: ConversationViewModel

    private var cancellables = Set<AnyCancellable>()
    private var isGeneratingReply: Bool = false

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
            if self.state == .speaking && !self.isGeneratingReply {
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
        // Interrupt Buddy immediately if Buddy is currently speaking or generating
        if synthesisService.isSpeaking || isGeneratingReply {
            conversationViewModel.cancelGeneration()
            synthesisService.stopSpeaking()
            isGeneratingReply = false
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
        if synthesisService.isSpeaking || isGeneratingReply {
            conversationViewModel.cancelGeneration()
            synthesisService.stopSpeaking()
            isGeneratingReply = false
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
        isGeneratingReply = false
        conversationViewModel.cancelGeneration()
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
        lastBuddyReply = ""
        state = .processing
        isGeneratingReply = true
        conversationViewModel.companionState.setMood(.thinking, customStatus: "Thinking...")

        let streamVoiceEnabled = conversationViewModel.store.settings.streamingVoiceSpeechEnabled && !synthesisService.isMuted
        let voiceID = conversationViewModel.store.settings.selectedVoiceIdentifier
        let rate = conversationViewModel.store.settings.voiceSpeakingRate
        var spokenPrefixCount = 0

        await conversationViewModel.sendMessage(cleaned) { [weak self] partialText in
            guard let self, self.isGeneratingReply else { return }
            self.lastBuddyReply = partialText
            self.lastReplySource = self.conversationViewModel.streamingSource

            guard streamVoiceEnabled else { return }
            let remaining = String(partialText.dropFirst(min(spokenPrefixCount, partialText.count)))
            if let sentenceEnd = Self.findCompleteSentenceBoundary(in: remaining) {
                let sentence = String(remaining[..<sentenceEnd]).trimmingCharacters(in: .whitespacesAndNewlines)
                let consumedCount = remaining.distance(from: remaining.startIndex, to: sentenceEnd)
                spokenPrefixCount += consumedCount
                if !sentence.isEmpty {
                    self.state = .speaking
                    self.conversationViewModel.companionState.setMood(.talking, customStatus: "Speaking...")
                    self.synthesisService.enqueueChunk(sentence, voiceIdentifier: voiceID, rate: rate)
                }
            }
        }

        let wasInterrupted = !isGeneratingReply
        isGeneratingReply = false
        guard !wasInterrupted else { return }

        if let reply = conversationViewModel.activeConversation?.messages.last(where: { $0.role == .assistant }) {
            lastBuddyReply = reply.content
            lastReplySource = reply.source

            if synthesisService.isMuted {
                state = .idle
                conversationViewModel.companionState.setMood(.happy)
                return
            }

            if streamVoiceEnabled && spokenPrefixCount > 0 {
                let tail = String(reply.content.dropFirst(min(spokenPrefixCount, reply.content.count)))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !tail.isEmpty {
                    state = .speaking
                    conversationViewModel.companionState.setMood(.talking, customStatus: "Speaking...")
                    synthesisService.enqueueChunk(tail, voiceIdentifier: voiceID, rate: rate)
                } else if !synthesisService.isSpeaking {
                    state = .idle
                    conversationViewModel.companionState.setMood(.happy)
                }
            } else {
                state = .speaking
                conversationViewModel.companionState.setMood(.talking, customStatus: "Speaking...")
                synthesisService.speak(reply.content, voiceIdentifier: voiceID, rate: rate)
            }
        } else {
            state = .idle
        }
    }

    /// Detects a natural sentence boundary for low-latency streaming TTS without chopping abbreviations or fragments.
    public static func findCompleteSentenceBoundary(in text: String) -> String.Index? {
        guard text.count >= 28 else { return nil }
        let terminators: Set<Character> = [".", "!", "?", "\n"]
        var index = text.startIndex
        while index < text.endIndex {
            let char = text[index]
            let nextIndex = text.index(after: index)
            if terminators.contains(char) {
                if nextIndex == text.endIndex || text[nextIndex].isWhitespace {
                    return nextIndex
                }
            }
            index = nextIndex
        }
        return nil
    }
}
