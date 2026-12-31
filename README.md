# HIGH BUDDY 3.0

**An exceptionally capable, private, fully local AI companion for iOS (iOS 17+)** powered by **Qwen 3.5 4B Instruct (`Q4_K_M` GGUF)** running natively on-device via **`llama.cpp` + Apple Metal** — with zero cloud inference, zero paid APIs, zero API keys, and zero accounts.

## What's New in 3.0.0

- **Flagship Qwen 3.5 4B Instruct Default**: Primary local conversational model (`ggml-org/Qwen3.5-4B-GGUF`, Q4_K_M, Apache 2.0) with pinned LFS SHA-256 verification and automatic Fast / Deliberate thinking-mode routing (`AIReasoningRouter`).
- **Configurable Thinking Budgets & Runtime Safeguards**: Choose **Automatic**, **Fast**, or **Deliberate** reasoning with a configurable thinking token budget (`64–768` tokens) that cleanly transitions out of `<think>` without exposing hidden traces, plus generation timeouts, real Mach `phys_footprint` memory tracking, staged load progress, and thermal/RAM adaptation.
- **Strict 12-Category Benchmarking & Model Comparison**: Rebuilt `AIBenchmarkSuite` covering Categories A–L (Naturalness, Multi-Step, Logic, Instruction, Uncertainty, Context Retention, Long Consistency, Creative, Math, Programming, Relevance, Repetition) routed strictly to the selected provider & model — zero silent fallback — with a side-by-side `ModelComparisonView`.
- **Sandboxed Structured Tool Calling (`Tools/`)**: Allowlisted JSON `<tool_call>` parser & executor covering local conversation search, approved memory retrieval, settings/session inspection, offline facts/games/stories, local ambient audio control, authorized reminders, and optional keyless public lookups with explicit external-source attribution.
- **Expanded 8-Personality Engine**: Adds **Creativity**, **Emotional Warmth**, and **Conversational Initiative** sliders alongside Humor, Energy, Formality, Curiosity, Verbosity, Enthusiasm, Intensity, Voice, and Speed, plus long-conversation consistency anchors.
- **3-Layer Memory Inspection**: Short-Term active topics, Session summaries, and user-approved Persistent SwiftData memories with live inspection of exact memories supplied to the last prompt.
- **Wellbeing & Emergency Support Layer**: Preserves unrestricted ordinary chat and harmless humor while reliably handling acute distress, medical emergencies, self-harm crises, impaired driving, and substance-harm requests consistently across every AI provider.

## Documentation

- [Architecture](Documentation/ARCHITECTURE.md)
- [AI Providers](Documentation/AI-PROVIDERS.md)
- [Model Library & Verified SHA-256 Catalog](Documentation/MODEL-LIBRARY.md)
- [3-Layer Memory System](Documentation/MEMORY-SYSTEM.md)
- [Voice System](Documentation/VOICE-SYSTEM.md)
- [Real Benchmarks & Methodology](Documentation/BENCHMARKS.md)
- [Privacy Guarantees](Documentation/PRIVACY.md)
- [Safety & Wellbeing Architecture](Documentation/SAFETY.md)
- [Build Instructions](Documentation/BUILD-INSTRUCTIONS.md)
- [Release Notes (v3.0.0)](Release-Notes.md)
- [Test Results](Documentation/TEST-RESULTS.md)
