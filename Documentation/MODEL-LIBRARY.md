# HIGH BUDDY 3.0 — Model Library & Verified Provenance

All large GGUF model weights are kept separate from `HIGH-BUDDY-V3.0.0.ipa` and are downloaded strictly upon explicit user consent over HTTPS from verified Hugging Face repositories. Every download is verified for:
1. Valid `GGUF` binary magic header (`0x47 0x47 0x55 0x46`)
2. Minimum file size integrity check
3. Exact streaming **SHA-256** digest verification (`CryptoKit`, 4 MB chunks for low peak memory) against the pinned Hugging Face LFS digest below.

## Verified Compatible GGUF Catalog (`AIModelRegistry.swift`)

| Model ID | Name | Architecture | Template | Exact Size | Est. RAM | License | Source Repo | Pinned SHA-256 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `qwen3.5-4b-q4km` | **Qwen 3.5 4B Instruct (Flagship)** | Hybrid Gated DeltaNet + Attention (`qwen35`) | ChatML (`<\|im_start\|>`) | 3,032,091,584 B (~3.03 GB) | ~3.5 GB | Apache 2.0 | `ggml-org/Qwen3.5-4B-GGUF` | `217002fa8008ef4fc6d548353a3aebef055a96e6ff8e0e2c0953ef8254a89c14` |
| `qwen3.5-2b-q4km` | Qwen 3.5 2B Instruct (Balanced) | Hybrid Gated DeltaNet + Attention (`qwen35`) | ChatML (`<\|im_start\|>`) | 1,280,835,840 B (~1.28 GB) | ~1.9 GB | Apache 2.0 | `unsloth/Qwen3.5-2B-GGUF` | `aaf42c8b7c3cab2bf3d69c355048d4a0ee9973d48f16c731c0520ee914699223` |
| `qwen3.5-0.8b-q4km` | Qwen 3.5 0.8B (Ultra-Light) | Hybrid Gated DeltaNet + Attention (`qwen35`) | ChatML (`<\|im_start\|>`) | 532,517,120 B (~533 MB) | ~0.9 GB | Apache 2.0 | `unsloth/Qwen3.5-0.8B-GGUF` | `bd258782e35f7f458f8aced1adc053e6e92e89bc735ba3be89d38a06121dc517` |
| `gemma-4-e2b-q4km` | Gemma 4 E2B Instruct | Gemma 4 Edge PLE (`gemma4`) | Gemma (`<start_of_turn>`) | 3,106,738,272 B (~3.11 GB) | ~3.6 GB | Gemma Terms | `unsloth/gemma-4-E2B-it-GGUF` | `740185b21d22ceb83a11c3aa62ad5842ef32c70f6096d756bbee85a1e4ec34b8` |
| `llama-3.2-3b-q4km` | Llama 3.2 3B Instruct | Llama 3.2 GQA (`llama`) | Llama 3 (`<\|start_header_id\|>`) | 2,019,377,696 B (~2.02 GB) | ~2.6 GB | Llama 3.2 Community | `bartowski/Llama-3.2-3B-Instruct-GGUF` | `6c1a2b41161032677be168d354123594c0e6e67d2b9227c84f296ad037c728ff` |

## Lifecycle & Memory Management

- Multiple models can remain downloaded on disk simultaneously in `Application Support/HighBuddy/Models/`.
- Only **one** model is ever loaded into RAM/Metal memory at a time; switching models automatically calls `unloadActiveModel()` before loading the newly selected model.
- Incomplete downloads (`.resume` / `.part`) are automatically detected, resumable via `URLSessionDownloadTask(withResumeData:)`, and cleanable in one tap.
- Compatibility warnings are computed read-only from runtime device memory (`ProcessInfo.physicalMemory` and `os_proc_available_memory()`).
