# HIGH BUDDY 3.0 — Privacy Guarantees

HIGH BUDDY is engineered as a **100% local-first** iOS application with transparent permissions and zero cloud AI dependencies.

## Core Guarantees

- **Zero Mandatory API Keys or Cloud AI**: Every LLM prompt, streamed reply, memory, and benchmark runs strictly on-device.
- **Zero User Accounts & Zero Trackers**: No login, no analytics SDKs, no ad tracking, and no telemetry.
- **Privacy-Safe Model Downloads**: Downloading verified GGUF weights from Hugging Face (`ggml-org`, `unsloth`, `bartowski`) happens **only when the user explicitly taps Download**, uses HTTPS only, verifies `GGUF` magic bytes + pinned **SHA-256** digest, and never accesses or transmits conversation history.
- **User-Controlled 3-Layer Memory**: Candidate memories require explicit user approval; `MemoryManager.containsSensitivePersonalData(_:)` blocks passwords, SSNs, card numbers, and API keys; users can inspect, edit, or delete any memory or wipe all local data at any time.
- **No Background Audio Recording**: Microphone audio is processed live in foreground Voice Mode only and never saved to disk.
- **Keychain & Face ID Protection**: Optional biometric app lock (`LocalAuthentication`) and Keychain-encrypted Trusted Contact phone storage.
- **Optional Keyless Public APIs**: Explore integrations and the `public_lookup` tool (Wikipedia, Open-Meteo, Open Library, iTunes Search) are strictly opt-in (`allowPublicAPIIntegrations`), never transmit private chats, and degrade gracefully offline.
- **Privacy Manifest**: Includes Apple-compliant `Resources/PrivacyInfo.xcprivacy`.
