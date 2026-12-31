import Foundation

public struct PrivacyGuarantee: Identifiable, Sendable {
    public let id = UUID()
    public let title: String
    public let detail: String
    public let sfSymbol: String
}

public enum PrivacyAuditInfo {
    public static let guarantees: [PrivacyGuarantee] = [
        PrivacyGuarantee(
            title: "100% Local-First Conversations",
            detail: "Your chats, session notes, and favorites stay strictly on your iPhone in SwiftData. Nothing is sent to external AI servers.",
            sfSymbol: "lock.shield.fill"
        ),
        PrivacyGuarantee(
            title: "Zero Trackers & Zero Accounts",
            detail: "No sign-up, no analytics SDKs, no ad identifiers, and no hidden telemetry.",
            sfSymbol: "hand.raised.fill"
        ),
        PrivacyGuarantee(
            title: "No Background Audio Recording",
            detail: "Microphone access is active only while you speak in Voice Mode. Raw audio is never saved to disk.",
            sfSymbol: "mic.slash.fill"
        ),
        PrivacyGuarantee(
            title: "Keychain Protected Safety Contact",
            detail: "Your optional trusted contact phone number is encrypted in Apple Keychain on this device only.",
            sfSymbol: "key.fill"
        ),
        PrivacyGuarantee(
            title: "On-Device Open-Weight LLMs",
            detail: "Language model inference runs locally via llama.cpp + Metal. Downloading or verifying a GGUF model never grants access to or transmits your conversation history.",
            sfSymbol: "cpu.fill"
        ),
        PrivacyGuarantee(
            title: "Optional Free Public APIs Only",
            detail: "Explore tools (Open-Meteo, Wikipedia, Open Library, iTunes Search) only query public topic lookups when you tap them — never your private chats.",
            sfSymbol: "globe"
        )
    ]
}
