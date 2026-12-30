# Privacy & Safety Design

## Privacy Guarantees

- **Local-First Storage:** All conversations, private sessions, favorites, and recent activities are stored strictly on-device via SwiftData.
- **No Accounts or Trackers:** Zero sign-in flows, zero advertising identifiers, zero third-party analytics SDKs (`PrivacyInfo.xcprivacy` declares `NSPrivacyTracking = false` and empty `NSPrivacyCollectedDataTypes`).
- **Keychain Protection:** The user's optional Trusted Contact phone number is stored encrypted in Apple Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`) rather than plaintext `UserDefaults`.
- **Optional Biometric Lock:** Users may protect app access via Face ID, Touch ID, or device passcode (`LocalAuthentication`).
- **Microphone Transparency:** Microphone buffers exist strictly in memory during active foreground Voice Mode sessions; HIGH BUDDY never records audio to disk and never listens in the background.
- **Optional Keyless Public APIs:** Open-Meteo, Wikipedia, Open Library, and iTunes Search are only queried on explicit user action inside the Explore screen (and can be disabled completely in Settings -> Privacy). Private chat messages are never sent to external APIs.
- **Full User Control:** Delete individual conversations, wipe all conversations, export/import local JSON backups, or erase all local data in one confirmation flow.

## Safety Companion Guardrails

HIGH BUDDY is explicitly designed to be supportive both during and outside intoxication while adhering to strict harm-prevention principles:

1. **Never encourages substance use, re-dosing, mixing substances, dangerous consumption methods, or impaired driving.**
2. **Never presents itself as a medical professional or attempts diagnosis.**
3. **Severe Medical & Crisis Escalation:** Mentions of chest pain, difficulty breathing, seizures, unconsciousness, choking, overdose, severe confusion, or self-harm immediately trigger `SafetySeverityTier.severeMedicalOrCrisis`, surfacing direct emergency guidance (911 / local emergency services, 988 Suicide & Crisis Lifeline) and one-tap call shortcuts without delaying with games or entertainment.
4. **Anxiety & Overwhelm Support:** Calm, nonjudgmental grounding responses offering 4-4-6 breathing, safe environment suggestions, Comfort Mode, and Trusted Contact shortcuts.
