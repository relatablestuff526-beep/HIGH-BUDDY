# HIGH BUDDY 3.0 — AI Providers

HIGH BUDDY uses a modular `AIProvider` protocol (`AIEngine/AIProvider.swift`) so multiple local inference backends can coexist cleanly without coupling UI or conversation logic to one vendor.

| Provider ID | Display Name | Role | Requirements | Notes |
| --- | --- | --- | --- | --- |
| `llamacpp.local` | Local LLM (`llama.cpp` + Metal) | **Default Primary** | Physical `arm64` iOS 17+ device + downloaded GGUF | Powered by official `ggml-org/llama.cpp` XCFramework (`b13844`). Supports Metal GPU acceleration, streaming tokens, KV-cache clearing, Qwen 3.5 thinking budgets, cancellation, timeout enforcement, and memory-pressure unloading. |
| `apple.foundation_models` | Apple Foundation Models | Optional Secondary | iOS 26+ Apple Intelligence hardware | Opt-in alternative via `AppleFoundationProvider`. Never the default primary AI. |
| `litert.local` | LiteRT-LM | Modular Extensible Slot | Future `.litertlm` runtime bundle | Preserved as a clean provider slot (`LiteRTProvider`) for future LiteRT-LM integration without modifying `AIConversationEngine`. |
| `apple.natural_language` | Apple NaturalLanguage | Offline Fallback | Any iOS 17+ device or Simulator | Provides deterministic sentiment/entity/intent analysis when no GGUF model is installed or when running in iOS Simulator (upstream `llama.cpp` XCFramework omits `ios-simulator` slices). |

## Strict Benchmark Routing Rule

In **Model Benchmarks (`AIBenchmarkView`)**, every test runs strictly against the explicitly selected provider ID and model ID:
- Selecting `llamacpp.local` + `Qwen 3.5 4B` on a device without the model downloaded returns an explicit `modelFileNotFound` error rather than silently falling back to `apple.natural_language`.
- Every benchmark result explicitly logs `selectedProviderID`, `actualProviderID`, `selectedModelID`, and `didFallback`.
