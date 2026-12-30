import XCTest
import AVFoundation
@testable import HighBuddy

@MainActor
final class VoiceAndSpeechTests: XCTestCase {
    func testVoiceActivityMonitorThresholdAndRMS() {
        let monitor = VoiceActivityMonitor(speechThreshold: 0.1)
        XCTAssertFalse(monitor.isSpeechDetected(level: 0.05))
        XCTAssertTrue(monitor.isSpeechDetected(level: 0.25))

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 512)!
        buffer.frameLength = 512
        if let channel = buffer.floatChannelData?[0] {
            for i in 0..<512 { channel[i] = 0.05 }
        }
        let rms = VoiceActivityMonitor.normalizedRMS(from: buffer)
        XCTAssertGreaterThan(rms, 0.3)
        XCTAssertLessThanOrEqual(rms, 1.0)
    }

    func testSpeechPermissionStateMessagesAreClear() {
        XCTAssertTrue(SpeechPermissionState.authorized.isReady)
        XCTAssertFalse(SpeechPermissionState.microphoneDenied.isReady)
        XCTAssertFalse(SpeechPermissionState.speechDenied.isReady)
        XCTAssertFalse(SpeechPermissionState.recognizerUnavailable.isReady)
        XCTAssertTrue(SpeechPermissionState.microphoneDenied.userMessage.contains("Microphone"))
    }

    func testSpeechSynthesisMuteAndStopBehavior() {
        let tts = SpeechSynthesisService()
        tts.setMuted(true)
        XCTAssertTrue(tts.isMuted)
        var finishedCalled = false
        tts.onSpeechFinished = { finishedCalled = true }
        tts.speak("Hello friend")
        XCTAssertFalse(tts.isSpeaking)
        XCTAssertTrue(finishedCalled)
        tts.stopSpeaking()
        XCTAssertFalse(tts.isSpeaking)
    }

    func testVoiceViewModelHandlesRecognizedTranscript() async {
        let store = PersistenceStore(inMemory: true)
        let companion = CompanionStateController()
        let convoVM = ConversationViewModel(store: store, engine: ConversationEngine(), companionState: companion)
        let recognition = SpeechRecognitionService()
        let synthesis = SpeechSynthesisService()
        synthesis.setMuted(true) // Prevent simulator audio hangs during CI

        let voiceVM = VoiceCompanionViewModel(
            recognitionService: recognition,
            synthesisService: synthesis,
            conversationViewModel: convoVM
        )

        await voiceVM.handleRecognizedSpeech("Tell me a weird fact")
        XCTAssertEqual(voiceVM.lastUserTranscript, "Tell me a weird fact")
        XCTAssertFalse(voiceVM.lastBuddyReply.isEmpty)
        XCTAssertEqual(voiceVM.lastReplySource, .entertainmentEngine)
        XCTAssertEqual(voiceVM.state, .idle)
    }
}
