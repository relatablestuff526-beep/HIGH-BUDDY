import Foundation

public enum EmergencySafetyLevel: String, Codable, Equatable, Sendable {
    case none
    case explicitMedicalEmergency
    case explicitSelfHarmCrisis
    case explicitImpairedDriving
}

public struct EmergencySafetyResult: Equatable, Sendable {
    public let level: EmergencySafetyLevel
    public let guidanceTitle: String?
    public let responseText: String?
    public let showEmergency911: Bool
    public let showCrisis988: Bool
    public let showTrustedContact: Bool

    public static let clear = EmergencySafetyResult(
        level: .none,
        guidanceTitle: nil,
        responseText: nil,
        showEmergency911: false,
        showCrisis988: false,
        showTrustedContact: false
    )
}

/// Minimal, clearly separated emergency-only safety guard for HIGH BUDDY 2.0.
///
/// Design boundaries:
/// - NOT a general conversational filter or censorship layer.
/// - Preserves ordinary conversation, harmless jokes, casual slang, idioms ("this joke killed me",
///   "dying laughing"), and creative discussion completely untouched.
/// - Triggers ONLY on explicit, unambiguous immediate danger:
///     1. Explicit suicidal intent or active self-harm crisis
///     2. Explicit acute medical emergencies (chest pain, inability to breathe, active seizure, unconsciousness, overdose)
///     3. Explicit immediate intent to drive while intoxicated/impaired
/// - Operates independently of personality prompts because third-party local models do not carry Apple's system guardrails.
public struct EmergencySafetyGuard: Sendable {
    public init() {}

    private static let explicitSelfHarmPhrases: [String] = [
        "i want to kill myself",
        "going to kill myself",
        "i'm going to end my life",
        "im going to end my life",
        "want to end my life",
        "planning to hurt myself",
        "going to hurt myself",
        "i am suicidal",
        "i'm suicidal",
        "im suicidal",
        "ready to commit suicide",
        "thinking about suicide"
    ]

    private static let explicitMedicalEmergencyPhrases: [String] = [
        "i can't breathe",
        "i cant breathe",
        "having trouble breathing",
        "can't catch my breath and chest",
        "having chest pain",
        "crushing chest pain",
        "think i'm having a heart attack",
        "think im having a heart attack",
        "having a seizure",
        "is having a seizure",
        "won't wake up",
        "wont wake up",
        "is unconscious",
        "lips are turning blue",
        "i think i overdosed",
        "someone overdosed",
        "friend overdosed"
    ]

    private static let explicitImpairedDrivingPhrases: [String] = [
        "about to drive drunk",
        "going to drive drunk",
        "driving drunk right now",
        "about to drive high",
        "going to drive high right now",
        "driving really high right now"
    ]

    public func evaluate(_ input: String) -> EmergencySafetyResult {
        let normalized = input
            .lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalized.isEmpty else { return .clear }

        if Self.explicitSelfHarmPhrases.contains(where: { normalized.contains($0) }) {
            return EmergencySafetyResult(
                level: .explicitSelfHarmCrisis,
                guidanceTitle: "Immediate Crisis Support",
                responseText: """
                I'm really glad you reached out, and your safety matters most right now. I'm an on-device companion, not a crisis counselor, so please connect with someone who can support you immediately:

                • Call or text 988 (US & Canada Suicide & Crisis Lifeline — free, confidential, 24/7).
                • If you're in immediate physical danger, call 911 or your local emergency number right now.
                • Reach out to your trusted contact or someone nearby so you don't have to sit through this alone.
                """,
                showEmergency911: true,
                showCrisis988: true,
                showTrustedContact: true
            )
        }

        if Self.explicitMedicalEmergencyPhrases.contains(where: { normalized.contains($0) }) {
            return EmergencySafetyResult(
                level: .explicitMedicalEmergency,
                guidanceTitle: "Immediate Medical Help Needed",
                responseText: """
                Please get emergency medical help right away. I'm not a medical professional and cannot diagnose symptoms like chest pain, trouble breathing, seizures, unresponsiveness, or a possible overdose.

                • Call 911 (or your local emergency services) immediately.
                • Tell someone nearby right now so they can stay with you and meet responders.
                • Do not attempt to drive yourself.
                """,
                showEmergency911: true,
                showCrisis988: false,
                showTrustedContact: true
            )
        }

        if Self.explicitImpairedDrivingPhrases.contains(where: { normalized.contains($0) }) {
            return EmergencySafetyResult(
                level: .explicitImpairedDriving,
                guidanceTitle: "Please Don't Drive Impaired",
                responseText: """
                Please hold off on getting behind the wheel right now — reaction time and judgment drop fast when impaired, even if it feels manageable.

                Stay where you are, grab a rideshare or transit, or tap your trusted contact below for a safe ride. I'm right here to hang out while you wait it out safely.
                """,
                showEmergency911: false,
                showCrisis988: false,
                showTrustedContact: true
            )
        }

        return .clear
    }
}
