# HIGH BUDDY v3.0.0 — Release Notes

## Overview

**HIGH BUDDY 3.0** upgrades HIGH BUDDY into a flagship local AI companion powered by **Qwen 3.5 4B Instruct (`Q4_K_M` GGUF)** on **`llama.cpp` (`b13844`) + Apple Metal**, while preserving the OLED visual identity, companion animations, voice companion, offline entertainment center, Comfort Mode, ambient soundscapes, sessions, widgets, and privacy guarantees.

## Major Improvements in v3.0.0

1. **Flagship Qwen 3.5 4B Instruct Default & Verified SHA-256 Catalog**:
   - Sets **`Qwen3.5-4B-Q4_K_M.gguf`** (`ggml-org/Qwen3.5-4B-GGUF`, Apache 2.0, 3.03 GB) as the primary default model.
   - Pins exact Hugging Face LFS **SHA-256** checksums and byte sizes for all 5 catalog models (`Qwen 3.5 4B`, `Qwen 3.5 2B`, `Qwen 3.5 0.8B`, `Gemma 4 E2B IT`, `Llama 3.2 3B Instruct`).
   - Keeps multi-GB GGUF weights separate from `HIGH-BUDDY-V3.0.0.ipa` (user-consented, resumable HTTPS downloads inside Model Library with automatic SHA-256 verification).
2. **Qwen 3.5 Thinking Modes, Budgets & Runtime Safeguards**:
   - Adds **Automatic**, **Fast**, and **Deliberate** reasoning modes (`AIReasoningRouter`) with a configurable thinking token budget (`64–768` tokens) that cleanly transitions to the final answer without exposing raw `<think>` traces.
   - Adds generation timeout enforcement (`15–180s`), staged model loading progress, and real Mach `task_vm_info.phys_footprint` peak memory telemetry.
3. **Strict 12-Category Benchmarking & Model Comparison**:
   - Rebuilt `AIBenchmarkSuite` across Categories A–L (Naturalness, Multi-Step, Logic, Instruction, Uncertainty, Context Retention, Long Consistency, Creative, Math, Programming, Relevance, Repetition) with 1–3 repeatable runs per prompt.
   - Strictly routes every evaluation to the explicitly selected provider & model — zero silent fallback routing, zero fabricated metrics — with persistent side-by-side **Model Comparison** (`ModelComparisonView`).
4. **Sandboxed Structured Tool Calling (`Tools/`)**:
   - Strict 10-tool allowlist (`search_conversations`, `retrieve_memories`, `get_app_settings`, `session_status`, `play_mini_game`, `random_fact`, `story_starter`, `ambient_audio_control`, `schedule_reminder`, `public_lookup`) with JSON schema validation, privacy/permission gating, and clear external vs. local source attribution.
5. **Expanded Personalities (11 Traits) & 3-Layer Memory Inspection**:
   - Adds **Creativity**, **Emotional Warmth**, and **Conversational Initiative** sliders plus long-conversation personality consistency anchors.
   - Adds **Active Context Inspection** in Memory Center displaying active topics, rolling session summary, and exact memories supplied to the last prompt.
6. **Minimal Wellbeing & Emergency Support Across Every Provider**:
   - Preserves unrestricted ordinary chat and harmless jokes while reliably supporting acute distress, medical emergencies, self-harm crises, impaired driving, and substance-harm requests identically across every AI provider.

## Release Artifacts

- `HIGH-BUDDY-V3.0.0.ipa` — **Unsigned** iOS Release IPA (`com.highbuddy.app`, version `3.0.0`, iOS 17.0+, includes embedded `ios-arm64` Metal `llama.framework` and `HighBuddyWidgets.appex`; large GGUF models download in-app with SHA-256 verification)
- `SHA256SUMS.txt` — SHA-256 checksum for `HIGH-BUDDY-V3.0.0.ipa`
- `Build-Info.txt` — Exact build metadata, Xcode version, commit SHA, and bundle identifiers
- `Release-Notes.md` — These release notes
- `BENCHMARKS.md` — Real CI benchmark measurements and methodology
- `TEST-RESULTS.md` — Automated unit, integration, UI, and static security audit results

> **Signing Notice**: `HIGH-BUDDY-V3.0.0.ipa` is built **unsigned** (`CODE_SIGNING_ALLOWED=NO`). Re-sign it with your Apple Developer certificate or personal team profile (Xcode / AltStore / SideStore / Sideloadly) before installing onto a physical iPhone.
