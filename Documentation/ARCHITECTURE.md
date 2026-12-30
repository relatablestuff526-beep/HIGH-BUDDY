# HIGH BUDDY Architecture

## Modular Layering

HIGH BUDDY separates UI, orchestration, on-device intelligence, audio/speech hardware, safety routing, persistence, and integrations into focused modules:

| Folder | Responsibility |
| --- | --- |
| `App/` | `@main` entry point (`HighBuddyApp`), DI container (`AppContainer`), navigation & deep links (`AppRouter`, `RootView`), onboarding, biometric lock overlay. |
| `Core/` | Pure domain models (`ChatModels`, `PersonalityModels`, `SafetyModels`, `EntertainmentModels`, `SessionModels`, `SettingsModels`, `AmbientModels`, `PublicAPIModels`) and utilities (`HapticsManager`, `TextSanitizer`, `DateFormatting`, `SharedAppGroup`). |
| `DesignSystem/` | OLED black & graphite tokens (`HBTheme`), `GlassCard`, `AmbientGradientBackground`, `PrimaryActionButton`, empty/loading/error views, typography. |
| `Companion/` | Expressive animated character (`CompanionAvatarView` with 8 moods & 4 styles), live `CompanionWaveformView`, and `CompanionStateController`. |
| `Dashboard/` | Central `HomeDashboardView` with greeting, companion avatar, quick Chat/Voice/Comfort/Ambient/Session cards, suggestions, and recent activity. |
| `Conversation/` | `ConversationEngine`, `ConversationViewModel`, `ChatView`, `ConversationListView`, `MessageBubbleView`, and on-device Apple Vision `VisionTextScannerView`. |
| `AIEngine/` & `AIProviders/` | Modular `AIProvider` protocol, `AIProviderRegistry`, `FoundationModelsProvider` (`#if canImport(FoundationModels)`), `NaturalLanguageOnDeviceProvider` (`NLTagger`), `DeterministicConversationEngine`, `EntertainmentContentEngine`, and `SupportiveConversationEngine`. |
| `Voice/` & `Speech/` | `AudioSessionManager`, `VoiceActivityMonitor`, `SpeechRecognitionService`, `SpeechSynthesisService`, `VoiceCompanionViewModel`, and `VoiceCompanionView`. |
| `Personalities/` | 7 built-in personalities + Custom Personality editor (`PersonalityCatalog`, `PersonalityPickerView`, `CustomPersonalityEditorView`). |
| `Entertainment/`, `Games/`, `Stories/`, `Facts/` | Complete offline catalogs and interactive UIs for Random Questions, Would You Rather, 5 branching stories, 32 Weird Facts, and 8 playable mini games. |
| `Comfort/` & `Safety/` | `SafetyClassifier`, `SafetyCompanionView`, `TrustedContactSheet`, `ComfortModeView`, `BreathingExerciseView`, `GroundingExerciseView`, `BedtimeModeView`. |
| `Sessions/` | Optional private session tracking (`SessionManager`, `SessionsView`). |
| `Ambient/` | Real-time procedural `AVAudioEngine` DSP synthesizer (`AmbientAudioEngine`) and `AmbientVisualCanvas`. |
| `Networking/` & `Integrations/` | Testable `HTTPClient`, `NetworkError`, and free keyless clients for Open-Meteo, Wikipedia, Open Library, and iTunes Search. |
| `Persistence/` & `Security/` | SwiftData `@Model` schema (`SwiftDataModels`), `PersistenceStore`, `KeychainStore`, `BiometricAuthService`, and `PrivacyAuditInfo`. |
| `Widgets/` & `AppIntents/` | 4 WidgetKit Home Screen widgets sharing App Group `group.com.highbuddy.app` + 5 Siri/Shortcuts App Intents. |

## Conversation Routing Pipeline

Every user turn passes through `ConversationEngine` in strict priority order:

1. **Input Sanitization** (`TextSanitizer`)
2. **Safety Classifier** (`SafetyClassifier`) — Always runs first; immediately escalates severe medical symptoms or self-harm crises without delaying with humor/games, refuses impaired driving or substance encouragement, and grounds anxiety calmly.
3. **Supportive Engine** (`SupportiveConversationEngine`) — Activated in Comfort Mode or for emotional distress signals.
4. **Entertainment Engine** (`EntertainmentContentEngine`) — Handles direct requests for offline jokes, facts, riddles, Would You Rather, random questions, or mini-stories.
5. **Modular AI Providers** (`AIProviderRegistry`) — Uses Apple `FoundationModels` if compiled and available on-device, then Apple `NaturalLanguage` on-device NLP, and finally `DeterministicConversationEngine`.

Every message carries an explicit `ResponseSource` badge so deterministic or NLP replies are never misrepresented as LLM output.
