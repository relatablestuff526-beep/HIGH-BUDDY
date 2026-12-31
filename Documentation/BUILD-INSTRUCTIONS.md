# HIGH BUDDY 3.0 — Build Instructions

## Prerequisites (macOS)

- macOS 15+ with Xcode 16+ (iOS 17.0+ SDK)
- `XcodeGen` (`2.38.0+`, tested with `2.49.1`)
- `curl` & `unzip` (standard macOS tools)

## 1. Fetch Official `llama.cpp` XCFramework (`b13844`)

```bash
chmod +x Scripts/fetch_llama_xcframework.sh
./Scripts/fetch_llama_xcframework.sh
```

This downloads and verifies `Vendor/llama.xcframework` containing `ios-arm64` (Metal GPU accelerated) and `macos-arm64_x86_64` slices.

## 2. Generate the Xcode Project

```bash
xcodegen generate
open HighBuddy.xcodeproj
```

## 3. Build & Run

- **Physical iPhone (Recommended for Local LLM + Metal)**:
  1. Select your Apple Developer Team in Xcode Signing & Capabilities for both `HighBuddy` and `HighBuddyWidgets`.
  2. Build and run on a physical arm64 iOS 17+ device (8 GB+ RAM recommended for flagship **Qwen 3.5 4B Q4_K_M**).
  3. Open **Model Library** inside the app to download **Qwen 3.5 4B Instruct (Q4_K_M)** or any verified model with automatic SHA-256 verification.
- **iOS Simulator**:
  - Upstream `llama.cpp` XCFramework omits `ios-simulator` slices. The app compiles and runs cleanly on Simulator using `#if canImport(llama)` with transparent fallback to on-device Apple NaturalLanguage.

## 4. Re-Signing Unsigned Release IPA (`HIGH-BUDDY-V3.0.0.ipa`)

The GitHub Release IPA is built **unsigned** (`CODE_SIGNING_ALLOWED=NO`) in CI. Before installing onto a physical iPhone, re-sign `HIGH-BUDDY-V3.0.0.ipa` with your own Apple Developer certificate or personal team profile (e.g., via Xcode, AltStore, SideStore, or Sideloadly).
