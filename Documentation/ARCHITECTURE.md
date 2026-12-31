# HIGH BUDDY 3.0 — Architecture

## Modular Subsystem Layout

```
HIGH-BUDDY/
├── App/              # HighBuddyApp, AppContainer DI, AppRouter, RootView, Onboarding
├── Core/             # Chat, Personality (11 traits), Settings, Ambient, Entertainment models
├── DesignSystem/     # OLED theme, ambient gradients, glass cards, waveforms, haptics
├── Dashboard/        # HomeDashboardView with Active Model & Personality indicators
├── Companion/        # 8-mood animated CompanionAvatarView & CompanionStateController
├── Conversation/     # ChatView, MessageBubbleView, ConversationViewModel
├── AIEngine/         # Modular local AI engine:
│   ├── AIProvider.swift                 # Provider protocol, load states, real metrics
│   ├── AIConversationEngine.swift       # Central pipeline (Safety -> Context -> LLM -> Tools)
│   ├── AIProviderRegistry.swift         # Provider ordering & lifecycle management
│   ├── AIModelRegistry.swift            # 5 verified GGUF models with pinned SHA-256 digests
│   ├── AIModelManager.swift             # Resumable HTTPS downloads, SHA-256 & GGUF header checks
│   ├── AIInferenceConfiguration.swift   # Sampling params, AIReasoningMode, AIReasoningRouter
│   ├── AIContextManager.swift           # Sliding window, rolling summaries, persona anchors
│   ├── AIStreamingManager.swift         # Single-flight streaming guard & cancellation
│   ├── AIResponseProcessor.swift        # <think> stripping, stop tokens, repetition collapse
│   ├── DevicePerformanceMonitor.swift   # Runtime RAM, Mach phys_footprint, Metal, thermal
│   └── AIBenchmarkSuite.swift           # Strict 12-category evaluation & history store
├── AIProviders/
│   ├── LlamaCppProvider/                # Primary default: native llama.cpp b13844 + Metal actor
│   ├── AppleFoundationProvider/         # Optional secondary (iOS 26+ Apple Intelligence)
│   ├── LiteRTProvider/                  # Modular extensible LiteRT-LM slot
│   └── NaturalLanguageOnDeviceProvider.swift  # Offline iOS 17+ NLP fallback
├── Tools/            # Sandboxed allowlisted structured tool calling (Parser + Executor)
├── Memory/           # 3-Layer Memory (Short-Term topics, Session, Approved Persistent SwiftData)
├── ModelLibrary/     # Model Library, Config Sheet, Strict Benchmark View, Model Comparison
├── Voice/ & Speech/  # Streaming sentence-chunked AVSpeechSynthesizer + Apple Speech + VAD
├── Personalities/    # 7 built-in + Custom personality editor (11 behavioral traits)
├── Entertainment/ Games/ Stories/ Facts/  # Full offline entertainment suite
├── Comfort/ & Ambient/  # Breathing, grounding, procedural AVAudioEngine soundscapes
├── Safety/           # Minimal EmergencySafetyGuard + SafetyCompanionView + Trusted Contact
├── Sessions/         # Optional private session tracking & history
├── Integrations/ & Networking/  # Optional keyless public APIs + on-device Vision OCR
├── Persistence/ & Security/     # SwiftData + Keychain + Face ID + JSON Export/Import
├── Widgets/ & AppIntents/       # 4 WidgetKit widgets + 5 App Intents shortcuts
└── Tests/            # UnitTests, IntegrationTests, UITests
```

## Request Lifecycle

1. **Sanitization**: Removes null/control characters and normalizes length (`TextSanitizer`).
2. **Wellbeing & Emergency Guard (`EmergencySafetyGuard`)**: Runs before any AI provider and independently of personality prompts. Handles explicit medical emergencies, self-harm crises, impaired driving, substance harm requests, and acute distress while leaving ordinary chats and harmless jokes untouched.
3. **3-Layer Context & Memory Assembly (`AIContextManager` + `MemoryManager`)**:
   - Tracks active short-term topics and rolling session summary.
   - Retrieves only relevance-scored approved memories (`lastSuppliedMemories`).
   - Compresses/summarizes older turns beyond the token budget and adds a long-conversation personality consistency anchor after 10+ turns.
4. **Reasoning Mode Routing (`AIReasoningRouter`)**: Selects `fast` vs `deliberate` Qwen 3.5 thinking mode automatically (or per user override).
5. **Local Neural Inference (`LlamaCppProvider` → `LlamaCppRuntime`)**: Streams tokens via Metal GPU (`n_gpu_layers = 99`), enforces thinking token budget + generation timeout, measures real resident RAM via `task_vm_info`, and strips `<think>` blocks.
6. **Optional Structured Tool Execution (`AIToolCallParser` → `AIToolExecutor`)**: Validates `<tool_call>` JSON strictly against the 10-tool allowlist and appends clear provenance attribution (local vs external).
7. **Honest Fallback**: When running on Simulator or before a GGUF model is downloaded, falls back transparently to optional Apple Foundation Models or `NaturalLanguageOnDeviceProvider` with accurate source badges.
