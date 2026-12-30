# Privacy & Safety Design

## Privacy Guarantees

- **Local-First Storage:** All conversations, private sessions, favorites, and recent activities are stored strictly on-device via SwiftData.
- **No Accounts or Trackers:** Zero sign-in flows, zero advertising identifiers, zero third-party analytics SDKs (`PrivacyInfo.xcprivacy` declares `NSPrivacyTracking = false` and empty `NSPrivacyCollectedDataTypes`).
- **Keychain Protection:** The user's optional Trusted Contact phone number is stored encrypted in Apple Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`) rather than plaintext `UserDefaults`.
- **Optional Biometric Lock:** Users may protect app access via Face ID, Touch ID, or device passcode (`LocalAuthentication`).
- **Microphone Transparency:** Microphone buffers exist strictly in memory during active foreground Voice Mode sessions; HIGH BUDDY never records audio to disk and never listens in the background.
- **Optional Keyless Public APIs:** Open-Meteo, Wikipedia, Open Library, and iTunes Search are only queried on explicit user action inside the Explore screen (and can be disabled completely in Settings -> Privacy). Private chat messages are never sent to external APIs.
- **Full User Control:** Delete individual conversations, wipe all conversations, export/import local JSON backups, or erase all local data in one confirmation flow.

## Safety Companion Hub

HIGH BUDDY provides a dedicated, nonjudgmental **Safety Companion** screen (`SafetyCompanionView`) accessible from the Home Dashboard and Comfort Mode:

1. **Keychain-Protected Trusted Contact:** One-tap call or text shortcut to a trusted person stored encrypted on-device.
2. **Clear Emergency Resources:** Direct 911 and 988 quick-call buttons and clear red-flag symptom awareness (HIGH BUDDY never presents itself as a medical professional).
3. **Calm Grounding Shortcut:** One-tap entry into Comfort Mode breathing and 5-4-3-2-1 grounding exercises.
4. **Chat Freedom:** Per user request, automatic keyword interception (`SafetyClassifier.swift`) was removed from text chat while keeping the Safety Companion hub and Comfort Mode easily accessible.
