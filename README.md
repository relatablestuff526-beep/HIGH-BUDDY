# HIGH BUDDY 2.0

**A private, offline-first, on-device AI companion for iOS (iOS 17+)** powered by local open-weight language models running natively on your iPhone via **`llama.cpp` + Metal** — with zero paid APIs, zero cloud inference, zero API keys, and zero accounts.

## What's New in 2.0.0

- **Real On-Device Open-Weight LLMs (`llama.cpp` `b13844` + Metal)**: Replaces Apple Foundation Models as the default primary AI with native Swift + Metal local LLM inference, streaming token output, KV-cache management, cancellation, and automatic memory/thermal protection.
- **Instant Offline AI Out of the Box**: `HIGH-BUDDY-v2.0.0.ipa` bundles **`Qwen3.5-2B-Q4_K_M.gguf`** (~1.38 GB, Apache 2.0) directly inside `BundledModels/` so offline neural chat and voice work immediately upon launch.
- **Model Library & Download Manager**: Browse, download, pause, resume, cancel, verify (GGUF magic header + streaming SHA-256), switch, and delete local models — including the flagship **`Qwen3.5-4B-Q4_K_M.gguf`** (3.03 GB), **`Qwen3.5-0.8B`**, **`Gemma 4 E2B IT`**, and **`Llama 3.2 3B Instruct`**.
- **Conversation Intelligence Overhaul**: Token-budgeted sliding window (`AIContextManager`) with automatic older-turn summarization, `<think>...</think>` trace suppression, robotic prefix cleanup, repetition loop protection, and personality-tuned generation parameters.
- **3-Layer Memory System (`MemoryCenterView`)**: Short-Term context, ephemeral Session notes, and user-approved Persistent memories in SwiftData with relevance-based retrieval, duplicate prevention, and sensitive-data blocking.
- **Voice AI Overhaul**: Shares the exact same conversation thread and local LLM as Text Chat with live sentence-chunked streaming speech synthesis (`AVSpeechSynthesizer`) and instant interruption.
- **Minimal Emergency Safety Architecture**: Dedicated `EmergencySafetyGuard` that handles explicit immediate emergencies (medical, crisis, impaired driving) independently of personality without censoring ordinary chats or harmless jokes.
- **All v1.0 Features Preserved**: OLED UI, 8-mood animated companion, 8 personalities + Custom editor, 7-section offline Entertainment Center + 8 Mini Games, Comfort Mode, procedural Ambient Soundscapes, Safety Companion hub, optional Private Sessions, keyless Public APIs (Open-Meteo, Wikipedia, Open Library, iTunes), Vision OCR, Face ID lock, JSON Export/Import, 4 WidgetKit Widgets, and 5 App Intents.

## Building Locally (macOS + Xcode 16+)

```bash
# 1. Fetch the official llama.cpp XCFramework (b13844)
./Scripts/fetch_llama_xcframework.sh

# 2. Optional: fetch Qwen3.5-2B-Q4_K_M.gguf to bundle inside the app
./Scripts/fetch_bundled_model.sh

# 3. Generate the Xcode project and open
xcodegen generate
open HighBuddy.xcodeproj
```

## Documentation

- [Model Compatibility, Substitution & Benchmarks](Documentation/MODEL_COMPATIBILITY_AND_BENCHMARKS.md)
- [System Architecture](Documentation/ARCHITECTURE.md)
- [Privacy, Security & Emergency Safety](Documentation/PRIVACY_AND_SAFETY.md)
- [Feature Implementation Registry](Documentation/FEATURE_REGISTRY.md)
- [Release Notes (v2.0.0)](Release-Notes.md)

## License

MIT License — see [LICENSE](LICENSE). Bundled and downloadable open-weight models remain subject to their respective upstream open licenses (Apache 2.0 for Qwen 3.5 and Gemma 4; Llama 3.2 Community License for Llama 3.2).
