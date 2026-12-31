# HIGH BUDDY v2.0.0 — Complete On-Device AI Rebuild

## Highlights

HIGH BUDDY 2.0 transforms HIGH BUDDY into a genuinely intelligent, private, fully on-device AI companion running open-weight language models directly on iPhone via **official `llama.cpp` (`b13844`) + Metal acceleration** — with zero cloud inference, zero paid APIs, zero API keys, and zero accounts.

### Bundled Offline LLM Included in `HIGH-BUDDY-v2.0.0.ipa`
- **`Qwen3.5-2B-Q4_K_M.gguf`** (~1.38 GB, Apache 2.0, `unsloth/Qwen3.5-2B-GGUF` from `Qwen/Qwen3.5-2B`) is embedded directly in `Payload/HighBuddy.app/BundledModels/` so real offline Qwen 3.5 conversations work immediately on first launch.
- **Why 2B inside the IPA & 4B in Model Library**: GitHub Releases enforces a hard 2 GiB (`2,147,483,648` byte) per-asset limit, which cannot hold `Qwen3.5-4B-Q4_K_M.gguf` (3.03 GB) inside a single `.ipa`. Users on 8 GB+ iPhones can download the flagship **`Qwen3.5-4B-Q4_K_M.gguf`** (`ggml-org/Qwen3.5-4B-GGUF`), **`Gemma 4 E2B IT`**, **`Llama 3.2 3B Instruct`**, or **`Qwen3.5-0.8B`** in one tap from the in-app **Model Library** with pause/resume and GGUF + SHA-256 verification.

### Major Upgrades in v2.0.0
1. **Modular Local AI Engine (`AIEngine/` & `AIProviders/`)**:
   - Primary default `LlamaCppProvider` + `LlamaCppRuntime` (Metal GPU acceleration, KV-cache management, streaming tokens, cancellation, background & memory-pressure auto-unload).
   - Optional secondary `AppleFoundationProvider` (iOS 26+ Apple Intelligence) and extensible `LiteRTProvider` slot, plus offline `NaturalLanguageOnDeviceProvider` fallback.
2. **Model Library, Download Manager, Config & Internal Benchmark Suite**:
   - Browse compatibility, RAM estimates, licenses, provenance, download progress, integrity digests, and configurable generation parameters (`temperature`, `top-p`, `top-k`, `repetition penalty`, `context length`, `max tokens`).
3. **Conversation Intelligence & 3-Layer Memory**:
   - Sliding-window `AIContextManager` with older-turn rolling summarization, `AIResponseProcessor` (`<think>` trace suppression, robotic prefix cleanup, repetition collapse), and user-approved SwiftData `MemoryManager` with relevance-based retrieval and sensitive-data blocking.
4. **Voice Companion Overhaul**:
   - Streams sentence-level spoken chunks directly from the local LLM over the same shared conversation thread, with instant interruption and cancellation.
5. **Minimal Emergency Safety Architecture (`EmergencySafetyGuard`)**:
   - Independent emergency-only protection for explicit medical emergencies, self-harm crises, and impaired driving — never censoring ordinary chats or harmless jokes.
6. **All v1.0 Features Preserved**:
   - OLED interface, 8-mood animated companion, 8 distinct personalities + custom sliders (including Enthusiasm & Personality Intensity), offline Entertainment Center + 8 Mini Games, Comfort Mode, Ambient Soundscapes, Safety Companion hub, Private Sessions, keyless Public APIs, Vision OCR, Face ID lock, JSON Export/Import, 4 WidgetKit Widgets, and 5 App Intents.

## Release Artifacts

- `HIGH-BUDDY-v2.0.0.ipa` — **Unsigned** iOS Release IPA (`com.highbuddy.app`, iOS 17.0+, includes embedded `llama.framework` and bundled `Qwen3.5-2B-Q4_K_M.gguf`)
- `SHA256SUMS.txt` — SHA-256 checksums for `HIGH-BUDDY-v2.0.0.ipa` and the bundled `Qwen3.5-2B-Q4_K_M.gguf`
- `Release-Notes.md` — These release notes

> **Important Signing Note**: `HIGH-BUDDY-v2.0.0.ipa` is built **unsigned** (`CODE_SIGNING_ALLOWED=NO`) in GitHub Actions without an Apple Developer signing certificate. It is **not** directly installable on stock iOS until re-signed with your own Apple Developer certificate or personal team provisioning profile (e.g., via Xcode, AltStore, SideStore, or Sideloadly).
