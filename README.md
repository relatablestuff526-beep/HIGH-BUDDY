# HIGH BUDDY

**HIGH BUDDY** is a privacy-first, offline-capable native iOS digital companion built with Swift and SwiftUI (iOS 17+). Designed for casual conversation, entertainment, relaxation, ambient soundscapes, and calm supportive interaction — with **zero paid APIs, zero API keys, zero mandatory user accounts, and zero cloud AI dependencies**.

---

## Highlights

- **Text & Natural Voice Companion** — Full persistent text conversations (SwiftData) plus a full-screen Voice Companion powered by Apple's `Speech`, `AVAudioEngine`, and `AVSpeechSynthesizer` with live audio waveforms, push-to-talk, optional foreground hands-free mode, selectable voices, and interruptible speech.
- **Modular On-Device Intelligence** — Clean `AIProvider` architecture supporting Apple's `FoundationModels` where available (`#if canImport(FoundationModels)` + `@available(iOS 26.0, *)`), gracefully falling back to Apple's on-device `NaturalLanguage` framework (`NLTagger` sentiment, entities, lexical analysis) and deterministic local engines. Every reply transparently displays its real source badge.
- **8 Companion Personalities** — *The Buddy*, *The Comedian*, *The Philosopher*, *The Science Nerd*, *The Chill Companion*, *The Storyteller*, *The Supportive Buddy*, and a fully tunable *Custom Personality* (humor, energy, formality, curiosity, length, voice, speed).
- **Offline Entertainment Center** — 6 categories of Random Questions, endless Would You Rather with absurdity slider, 5 branching multi-ending Interactive Stories, 32 Weird Facts across 8 topics, 8 playable Mini Games (Word Association, Memory Pulse, Number Guess, Trivia, Riddles, Pattern Recognition, Quick Reaction, Creative Challenges), Random Thoughts, and Conversation Starters.
- **Comfort Mode & Safety Companion** — 4-4-6 Guided Breathing with Core Haptics pulses, 5-4-3-2-1 Sensory Grounding, Bedtime Mode, Reduced Sensory / Quiet modes, gentle hydration check-ins, Keychain-protected Trusted Contact shortcut, and a deterministic high-priority `SafetyClassifier` that never encourages substance use, mixing, or impaired driving and immediately escalates severe medical symptoms.
- **Real-Time Procedural Ambient Soundscapes** — 100% original `AVAudioEngine` DSP synthesis for Rain, Ocean Waves, Night Wind, Soft White Noise, and Forest Breeze with sleep timer and external music app launchers.
- **Optional Free Keyless Public APIs** — Open-Meteo (Weather), Wikipedia REST API, Open Library (Books), and iTunes Search (Music) — strictly opt-in and offline-resilient.
- **On-Device Apple Vision** — Scan text or visual scenes from chosen photos completely on-device to chat about quotes, signs, or scenes.
- **Privacy & Native iOS Integration** — Local-first SwiftData persistence, optional Face ID / Touch ID lock (`LocalAuthentication`), JSON backup export/import, 4 WidgetKit Home Screen widgets, and 5 Siri/Shortcuts `AppIntents`.

---

## Requirements & Building Locally

- **Platform:** iOS 17.0+ (iPhone & iPad)
- **Toolchain:** Xcode 16+ & [XcodeGen](https://github.com/yonaskolb/XcodeGen)

```bash
brew install xcodegen
xcodegen generate
open HighBuddy.xcodeproj
```

Run tests from the command line:

```bash
xcodebuild test \
  -project HighBuddy.xcodeproj \
  -scheme HighBuddy \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

---

## Architecture & Documentation

- [Architecture Overview](Documentation/ARCHITECTURE.md)
- [Privacy & Safety Design](Documentation/PRIVACY_AND_SAFETY.md)
- [Feature Implementation Registry](Documentation/FEATURE_REGISTRY.md)
- [Release Notes](Release-Notes.md)

## Unsigned IPA Notice

Release artifacts (`HIGH-BUDDY-v1.0.0.ipa`) are **unsigned** iOS application archives built via GitHub Actions for transparency, inspection, and developer re-signing. They must be signed with your own Apple Developer certificate/provisioning profile (e.g., via Xcode or AltStore/Sideloadly) before installing on a physical iOS device.

## License

MIT License — see [LICENSE](LICENSE).
