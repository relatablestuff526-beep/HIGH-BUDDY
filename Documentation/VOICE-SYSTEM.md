# HIGH BUDDY 3.0 — Voice System

HIGH BUDDY's Voice Companion (`Voice/` & `Speech/`) connects directly to the active local LLM over the exact same conversation thread and 3-layer memory context as Text Chat.

## Native Apple Frameworks Used

- **Speech Recognition**: `Speech` (`SFSpeechRecognizer`, `SFSpeechAudioBufferRecognitionRequest`) + `AVAudioEngine` live input tap.
- **Text-to-Speech**: `AVFoundation` (`AVSpeechSynthesizer`, selectable English voices, adjustable speaking rate `0.35–0.65`).
- **Voice Activity Detection**: `VoiceActivityMonitor` computes normalized RMS energy from live PCM buffers for animated waveform visualization and silence commit in foreground hands-free mode.
- **Audio Session Management**: `AudioSessionManager` configures `.playAndRecord` with `.voiceChat` / speaker routing and handles system audio interruptions (phone calls, alarms) with automatic stop & recovery.

## Streaming Spoken Responses & Interruption

- When **Stream Spoken Sentences Live** is enabled (`streamingVoiceSpeechEnabled`), `VoiceCompanionViewModel` detects natural sentence boundaries (`findCompleteSentenceBoundary(in:)`) as tokens stream from `LlamaCppRuntime` and enqueues each completed sentence onto `SpeechSynthesisService.enqueueChunk(_:)` immediately — so HIGH BUDDY starts speaking before a long reply finishes generating.
- Tapping the microphone or **Stop** immediately cancels active LLM token generation (`cancelGeneration()`) and halts speech synthesis (`stopSpeaking()`).

## Privacy & Platform Boundaries

- **Foreground Only**: HIGH BUDDY does **not** run continuous background microphone listening.
- **Zero Audio Recording**: Live microphone audio buffers are streamed in memory to Apple's recognizer and are never written to disk.
- **Hardware Testing Note**: Real microphone capture, physical speaker acoustic echo behavior, and Apple Speech recognition accuracy on hardware are marked **DEVICE-ONLY**; VAD RMS math, permission state handling, mute/stop controls, sentence-boundary chunking, and voice-to-conversation flow are covered by automated unit tests (`VoiceAndSpeechTests`, `AIInferenceConfigAndBenchmarkTests`).
