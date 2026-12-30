# HIGH BUDDY v1.0.0 Release Notes

## Overview

Initial v1.0.0 release of **HIGH BUDDY** (`com.highbuddy.app`, iOS 17.0+), a privacy-first, offline-ready native iOS digital companion with text & voice conversations, adaptive personalities, offline entertainment, Comfort Mode, Safety Companion, procedural ambient soundscapes, Home Screen widgets, and App Intents.

## What's Included

- **Core Companion Experience:** Animated 8-mood companion character (`CompanionAvatarView`), OLED dark & adaptive light design system, onboarding, and central dashboard.
- **Text & Voice Conversations:** Persistent SwiftData chat threads, search, rename, regenerate, copy, on-device Apple Vision text/scene scanning, and full-screen Voice Companion (`Speech` + `AVAudioEngine` + `AVSpeechSynthesizer`) with live waveform visualization.
- **Transparent On-Device Intelligence:** Modular `AIProvider` stack with conditional Apple `FoundationModels` support (iOS 26+), Apple `NaturalLanguage` on-device NLP, and deterministic local/supportive/entertainment engines — clearly badged on every reply.
- **Personalities:** 7 built-in presets (*The Buddy*, *The Comedian*, *The Philosopher*, *The Science Nerd*, *The Chill Companion*, *The Storyteller*, *The Supportive Buddy*) plus a fully customizable *Custom Personality*.
- **Offline Entertainment Center:** Random Questions, endless Would You Rather, 5 branching Interactive Stories, 32 Weird Facts across 8 topics, 8 playable Mini Games, Random Thoughts, Conversation Starters, and Favorites.
- **Comfort Mode & Safety Companion:** 4-4-6 Guided Breathing with Core Haptics, 5-4-3-2-1 Grounding, Bedtime Mode, Quiet/Reduced Sensory modes, Keychain-stored Trusted Contact shortcut, and immediate safety escalation for severe medical or crisis signals.
- **Procedural Ambient Audio & Public APIs:** Original offline DSP soundscapes (Rain, Ocean, Wind, White Noise, Forest Breeze) plus optional keyless Open-Meteo, Wikipedia, Open Library, and iTunes Search exploration.
- **Widgets & Shortcuts:** 4 WidgetKit Home Screen widgets and 5 Siri/Shortcuts App Intents.

## Installation & Signing Notice

`HIGH-BUDDY-v1.0.0.ipa` is an **unsigned** Release archive exported from `generic/platform=iOS` in GitHub Actions (`CODE_SIGNING_ALLOWED=NO`). It is **not** signed with an Apple Developer certificate and cannot be installed directly on stock iOS devices without re-signing via Xcode or a signing tool (such as AltStore or Sideloadly) using your own Apple Developer identity.

Verify archive integrity with `SHA256SUMS.txt`:

```bash
shasum -a 256 -c SHA256SUMS.txt
```
