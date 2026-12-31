# HIGH BUDDY 2.0 — System Architecture

## Overview

HIGH BUDDY 2.0 is a native SwiftUI iOS application (minimum deployment target **iOS 17.0**) built around a local-first, privacy-preserving on-device LLM stack powered by **`llama.cpp` + Metal**, while preserving every offline entertainment, voice, comfort, safety, widget, and persistence subsystem from v1.0.

```
HIGH-BUDDY/
├── App/                  # Entry point, AppContainer DI, AppRouter, RootView, Onboarding
├── Core/                 # Shared domain models (Chat, Personality, Settings, ResponseSource)
├── DesignSystem/         # OLED theme tokens, ambient gradients, glass cards, waveforms
├── Dashboard/            # HomeDashboardView with Active Local Model indicator
├── Companion/            # 8-mood animated CompanionAvatarView & CompanionStateController
├── Conversation/         # ChatView, MessageBubbleView, ConversationViewModel
├── AIEngine/             # Modular AI core:
│   ├── AIProvider.swift
│   ├── AIConversationEngine.swift
│   ├── AIProviderRegistry.swift
│   ├── AIModelRegistry.swift
│   ├── AIModelManager.swift
│   ├── AIInferenceConfiguration.swift
│   ├── AIContextManager.swift
│   ├── AIStreamingManager.swift
│   ├── AIResponseProcessor.swift
│   ├── DevicePerformanceMonitor.swift
│   ├── AIBenchmarkSuite.swift
│   ├── DeterministicConversationEngine.swift
│   └── SupportiveConversationEngine.swift
├── AIProviders/
│   ├── LlamaCppProvider/          # Primary default: native llama.cpp C-API + Metal actor
│   ├── AppleFoundationProvider/   # Optional secondary (iOS 26+ Apple Intelligence)
│   ├── LiteRTProvider/            # Modular extensible LiteRT-LM provider slot
│   └── NaturalLanguageOnDeviceProvider.swift  # Offline iOS 17+ NLP fallback
├── Memory/               # 3-Layer Memory (Short-Term, Session, User-Approved Persistent)
├── ModelLibrary/         # Model Library, Download Manager, Config Sheet, Benchmark UI
├── Voice/ & Speech/      # Streaming sentence-chunked TTS + Speech Recognition + VAD
├── Personalities/        # 8 distinct behavioral personalities + Custom slider editor
├── Entertainment/ Games/ Stories/ Facts/  # Full offline entertainment suite
├── Comfort/ & Ambient/   # Guided breathing, grounding, procedural AVAudioEngine soundscapes
├── Safety/               # Minimal EmergencySafetyGuard + SafetyCompanionView + Trusted Contact
├── Sessions/             # Optional private session check-in & history
├── Integrations/ & Networking/ # Optional keyless public APIs + on-device Vision OCR
├── Persistence/ & Security/    # SwiftData + Keychain + Face ID + JSON Export/Import
├── Widgets/ & AppIntents/      # 4 WidgetKit widgets + 5 App Intents shortcuts
└── Tests/                # UnitTests, IntegrationTests, UITests
```

## Conversation Pipeline (`AIConversationEngine`)

1. **Sanitization**: Control-character removal and length normalization (`TextSanitizer`).
2. **Minimal Emergency Safety Check (`EmergencySafetyGuard`)**: Independent of personality prompts; triggers **only** on explicit immediate medical emergencies, explicit self-harm crises, or explicit impaired-driving intent. Ordinary chats, jokes, and idioms pass through untouched.
3. **3-Layer Context Assembly (`AIContextManager` + `MemoryManager`)**:
   - **Short-Term Memory**: Sliding window of recent turns constrained to the active model's token budget (`contextLength - maxResponseTokens`). Older turns are condensed into a compact rolling summary to prevent KV-cache overflow.
   - **Session Memory**: Ephemeral context notes for the current session.
   - **Persistent Memory**: User-approved SwiftData memories injected strictly via keyword relevance scoring (never dumping all memories into every prompt).
4. **Local Neural Inference (`LlamaCppProvider` → `LlamaCppRuntime`)**:
   - Primary default provider on `arm64` iOS devices via Metal GPU offloading (`n_gpu_layers = 99`) and adaptive thermal/RAM throttling (`DevicePerformanceMonitor`).
   - Streams tokens live to both Text Chat and Voice Mode (sentence-chunked `AVSpeechSynthesizer` queuing).
   - `AIResponseProcessor` strips hidden `<think>...</think>` blocks, trims stop tokens, removes robotic prefixes, and collapses repetition loops.
5. **Honest Fallback**: If running on iOS Simulator or if no GGUF model is currently installed, gracefully falls back to optional Apple Foundation Models (if opted in and supported), Offline Supportive/Entertainment engines, or `NaturalLanguageOnDeviceProvider`, always badging every reply with its real `ResponseSource`.
