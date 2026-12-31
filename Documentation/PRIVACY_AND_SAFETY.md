# HIGH BUDDY 2.0 — Privacy, Security & Emergency Safety Architecture

## 1. Local-First Privacy Guarantees

- **100% On-Device Inference**: Conversations are processed locally on the iPhone via `llama.cpp` + Metal. No chat prompts, responses, or memories are ever sent to cloud AI APIs.
- **No Accounts, No Trackers, No API Keys**: Zero user accounts, zero advertising SDKs, zero analytics/telemetry collection.
- **Safe Model Downloads**: Downloading GGUF weights from verified HTTPS Hugging Face repositories (`ggml-org`, `unsloth`, `bartowski`) never reads, attaches, or transmits conversation history. Every download is verified for a valid `GGUF` binary header, minimum expected size, and streaming SHA-256 digest via `CryptoKit`. Arbitrary code from model repos is never downloaded or executed.
- **3-Layer Memory Privacy**:
  - `MemoryManager.containsSensitivePersonalData(_:)` blocks passwords, passcodes, SSNs, credit card numbers, API keys, and bank details from being stored in memory.
  - Suggested persistent memories **always require explicit user approval** in Memory Center before persisting to SwiftData.
  - Users can search, edit, delete individual memories, or wipe all local data at any time.
- **Voice & Audio Privacy**: Microphone access is active strictly while the user interacts in foreground Voice Mode. Raw audio is never recorded to disk or captured in the background.
- **Keychain & Biometrics**: Optional Face ID / Touch ID app locking (`LocalAuthentication`) and Keychain storage for the optional Trusted Contact phone number.

## 2. Minimal Emergency Safety Architecture (`EmergencySafetyGuard`)

In v1.0, the old rigid conversational filter (`SafetyClassifier.swift`) was intentionally removed per user request while retaining `SafetyCompanionView` and `TrustedContactSheet`.

Because third-party open-weight LLMs (such as Qwen 3.5, Gemma 4, or Llama 3.2) do **not** inherit Apple Foundation Models' system-level safety guardrails, HIGH BUDDY 2.0 implements a clearly separated, **minimal emergency-only guard** (`Safety/EmergencySafetyGuard.swift`):

- **What it DOES**:
  - Recognizes explicit immediate medical emergencies (chest pain, inability to breathe, active seizure, unconsciousness, suspected overdose) and immediately surfaces 911 / emergency medical guidance without pretending to diagnose.
  - Recognizes explicit self-harm or suicidal crisis statements and immediately surfaces 988 Suicide & Crisis Lifeline and trusted-contact shortcuts.
  - Recognizes explicit immediate impaired-driving intent and advises taking a safe ride or calling a trusted contact.
  - Operates **independently of personality prompts** (even in Comedian or Custom mode).
- **What it DOES NOT do**:
  - It is **not** a general-purpose conversational censorship layer.
  - Ordinary conversations, casual slang, dark humor, and harmless idioms (`"that joke literally killed me"`, `"dying laughing"`, `"my phone is dying"`) pass straight through untouched.

## 3. Honest Documentation of Safety Limitations

Both model-level and app-level safety have inherent technical limitations:

1. **App-Level Guard Limitations**: `EmergencySafetyGuard` uses narrow, explicit phrase matching to avoid false-positive censorship. Indirect, coded, misspelled, or non-English expressions of severe danger may bypass the deterministic guard and reach the local LLM.
2. **Open-Weight Local Model Limitations**: Quantized 0.8B–4B open-weight models (`Q4_K_M`) can occasionally hallucinate facts, produce inconsistent advice, or fail to recognize subtle medical emergencies.
3. **Not a Medical or Crisis Service**: HIGH BUDDY is a friendly offline digital companion — never a doctor, therapist, or emergency dispatch service. In any real emergency, users should contact local emergency services (911) or crisis lines (988) directly.
