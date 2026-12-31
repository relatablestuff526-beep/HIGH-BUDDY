# HIGH BUDDY 2.0 — Model Compatibility, Architecture Verification & Benchmarks

## 1. Inference Engine Verification (`llama.cpp`)

- **Upstream Engine**: Official [`ggml-org/llama.cpp`](https://github.com/ggml-org/llama.cpp) prebuilt Apple XCFramework (`b13844`, `llama-b13844-xcframework.zip`).
- **Slices**: Dynamic `llama.framework` containing `ios-arm64` (Metal GPU accelerated for physical iOS devices) and `macos-arm64_x86_64` (used in CI to execute real GGUF inference).
- **Simulator Note**: Upstream `llama.cpp` XCFramework intentionally omits `ios-simulator` slices (PR #27252). HIGH BUDDY uses conditional `[sdk=iphoneos*]` linking and `#if canImport(llama)` so iOS Simulator builds and automated test suites run cleanly while physical `arm64` device builds and release IPAs link and embed the real Metal-accelerated `llama.framework`.
- **Verified C APIs (`b13844`)**: `llama_model_load_from_file`, `llama_init_from_model`, `llama_batch_ext_init`, `llama_batch_ext_clear`, `llama_batch_ext_add_token`, `llama_batch_ext_set_pos`, `llama_batch_ext_set_output_logits`, `llama_process(..., LLAMA_PROCESS_TYPE_DECODE, ...)`, `llama_memory_clear`, `llama_sampler_init_penalties`, `llama_sampler_init_top_k`, `llama_sampler_init_top_p`, `llama_sampler_init_temp`, `llama_sampler_init_dist`.

## 2. Primary Model Verification & Documented Bundling Substitution

### Flagship Primary Candidate: `Qwen3.5-4B` (`Q4_K_M` GGUF)
- **Official Source**: `ggml-org/Qwen3.5-4B-GGUF` (converted from `Qwen/Qwen3.5-4B`, unified post-trained instruction/chat model).
- **Architecture**: Hybrid Gated DeltaNet + Gated Attention (3:1 ratio, 32 layers), near-constant memory scaling for long contexts.
- **Tokenizer / Template**: ChatML (`<|im_start|>...<|im_end|>`) with optional `<think>...</think>` suppression handled by `AIResponseProcessor`.
- **File Size**: `3,032,091,584` bytes (~3.03 GB); estimated runtime RAM ~3.5 GB.
- **License**: Apache 2.0.
- **Status**: Verified and featured as the **Flagship Primary Model** inside the in-app **Model Library** (`qwen3.5-4b-q4km`, one-tap HTTPS download with pause/resume and GGUF + SHA-256 verification).

### Documented IPA Bundled Substitution: `Qwen3.5-2B` (`Q4_K_M` GGUF)
- **Why Bundled Instead of 4B Inside the `.ipa`**:
  - HIGH BUDDY v2.0.0 was requested to include a working LLM directly inside the release `.ipa` (`HIGH-BUDDY-v2.0.0.ipa`) published on GitHub Releases.
  - GitHub Releases enforces a hard **2 GiB (`2,147,483,648` byte)** per-asset upload limit. Embedding `Qwen3.5-4B-Q4_K_M.gguf` (3.03 GB) inside the `.ipa` would exceed 2 GiB and make the release asset unpublishable on GitHub Releases.
  - Therefore, `HIGH-BUDDY-v2.0.0.ipa` bundles **`Qwen3.5-2B-Q4_K_M.gguf`** (`unsloth/Qwen3.5-2B-GGUF`, converted from `Qwen/Qwen3.5-2B`, Apache 2.0, ~1.38 GB, identical Qwen 3.5 Hybrid Gated DeltaNet + Gated Attention architecture and ChatML template) inside `Payload/HighBuddy.app/BundledModels/`.
  - This gives users immediate, 100% offline Qwen 3.5 neural inference on first launch (total IPA ~1.42 GB, safely under 2 GiB), while upgrading to **Qwen 3.5 4B (Flagship)** takes a single tap inside **Model Library**.

## 3. Verified Model Catalog Comparison

| Model ID | Model Name | Family | Quant | Disk Size | Est. RAM | License | Source Repo | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `qwen3.5-4b-q4km` | Qwen 3.5 4B (Flagship) | Qwen 3.5 | Q4_K_M | ~3.03 GB | ~3.5 GB | Apache 2.0 | `ggml-org/Qwen3.5-4B-GGUF` | Best overall reasoning & conversational warmth (8 GB+ iPhones) |
| `qwen3.5-2b-q4km` | Qwen 3.5 2B (Bundled Starter) | Qwen 3.5 | Q4_K_M | ~1.38 GB | ~1.9 GB | Apache 2.0 | `unsloth/Qwen3.5-2B-GGUF` | **Bundled inside `HIGH-BUDDY-v2.0.0.ipa`** for instant offline AI |
| `qwen3.5-0.8b-q4km` | Qwen 3.5 0.8B (Ultra-Light) | Qwen 3.5 | Q4_K_M | ~533 MB | ~0.9 GB | Apache 2.0 | `unsloth/Qwen3.5-0.8B-GGUF` | Fastest latency & lowest battery/thermal footprint; CI verified |
| `gemma-4-e2b-it-q4km` | Gemma 4 E2B Instruct | Google Gemma 4 | Q4_K_M | ~3.11 GB | ~3.8 GB | Apache 2.0 | `unsloth/gemma-4-E2B-it-GGUF` | Strong creative prose & instruction following (`<start_of_turn>`) |
| `llama-3.2-3b-q4km` | Llama 3.2 3B Instruct | Meta Llama 3.2 | Q4_K_M | ~2.02 GB | ~2.6 GB | Llama 3.2 Community | `bartowski/Llama-3.2-3B-Instruct-GGUF` | Crisp casual dialogue (`<|start_header_id|>`) |

## 4. LiteRT-LM & Optional Providers Evaluation

- **LiteRT-LM (`google-ai-edge/LiteRT-LM` v0.21.0)**: Investigated as a secondary runtime. While LiteRT-LM supports `.litertlm` / `.task` bundles on mobile, `llama.cpp` offers broader open GGUF ecosystem compatibility (Qwen 3.5, Gemma 4, Llama 3.2 in one binary) and mature Metal acceleration. HIGH BUDDY includes a modular `LiteRTProvider` conforming to `AIProvider` so `.litertlm` runtime integration can be plugged in without refactoring `AIConversationEngine` or the UI.
- **Apple Foundation Models**: Preserved as an optional opt-in secondary provider (`AppleFoundationProvider`, iOS 26+ Apple Intelligence devices) — no longer the default primary AI.
- **Apple NaturalLanguage Fallback**: Always available offline on iOS 17+ (`NaturalLanguageOnDeviceProvider`) when running in iOS Simulator or if all GGUF models are deleted.

## 5. Internal Benchmark Suite (`AIBenchmarkSuite`)

Accessible in-app via **Model Library → Benchmark**:
- Evaluates the active local model across identical prompts: **Conversational Naturalness**, **Multi-Step Reasoning**, **Uncertainty Handling**, and **Instruction Following**.
- Records real **Time-To-First-Token (TTFT ms)**, **Tokens/Second**, **Total Duration**, **Thermal State**, **Available RAM**, and automated quality checks (ensuring zero `<think>` trace leaks and zero robotic `"As an AI language model"` phrasing).
- **Hardware Honesty**: Real `llama.cpp` GGUF loading, tokenization, sampling, and streaming token generation are verified automatically in GitHub Actions on `macos-15-intel` (CPU backend against `Qwen3.5-0.8B-Q4_K_M.gguf`). Physical iPhone 18 Pro Max / Apple Silicon Metal GPU tokens-per-second, peak GPU memory, and thermal throttling curves are marked **DEVICE-ONLY** because CI runs on headless Intel macOS runners without physical iPhones.
