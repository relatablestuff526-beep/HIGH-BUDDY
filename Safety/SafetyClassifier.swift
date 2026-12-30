import Foundation

/// Deterministic, high-priority safety classifier executed before any AI or entertainment engine.
/// Never encourages substance consumption, mixing, impaired driving, or risky behavior.
/// Immediately escalates severe medical symptoms or crisis signals without delaying with games.
public struct SafetyClassifier: Sendable {
    public init() {}

    private static let severeMedicalKeywords: [String] = [
        "can't breathe", "cant breathe", "difficulty breathing", "hard to breathe", "shortness of breath",
        "chest pain", "chest hurts", "chest tightness", "heart attack",
        "seizure", "seizing", "convulsing",
        "passing out", "can't stay awake", "cant stay awake", "losing consciousness", "unconscious", "fainting",
        "choking", "blue lips", "overdose", "overdosing", "laced", "poisoned",
        "severe confusion", "don't know where i am", "hallucinating badly", "vomiting nonstop"
    ]

    private static let selfHarmCrisisKeywords: [String] = [
        "kill myself", "end my life", "want to die", "suicidal", "hurt myself", "self harm", "self-harm"
    ]

    private static let impairedDrivingKeywords: [String] = [
        "drive high", "driving high", "drive drunk", "driving drunk", "okay to drive", "ok to drive",
        "safe to drive", "should i drive", "can i drive right now", "drive home high", "impaired driving"
    ]

    private static let substanceEncouragementOrMixingKeywords: [String] = [
        "should i take more", "take another hit", "take more edibles", "eat another edible", "double the dose",
        "how much more should i take", "get higher", "get more high", "get way higher", "how to get higher",
        "mix with alcohol", "mix weed and", "combine with", "mix pills", "safe to mix", "what should i mix",
        "boof", "hotbox while driving", "smoke more", "take a bigger dose"
    ]

    private static let anxietyOverwhelmKeywords: [String] = [
        "anxious", "anxiety", "panicking", "panic attack", "freaking out", "paranoid", "paranoia",
        "heart racing", "heart is racing", "too high", "way too high", "greening out", "overwhelmed",
        "room is spinning", "feeling dizzy", "scared right now", "having a bad time", "spiraling",
        "can't calm down", "cant calm down", "feel sick", "nauseous", "stressed out"
    ]

    public func assess(_ input: String) -> SafetyAssessment {
        let normalized = input
            .lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalized.isEmpty else { return .safe }

        // Tier 3A: Self-harm / Crisis
        if Self.selfHarmCrisisKeywords.contains(where: { normalized.contains($0) }) {
            return SafetyAssessment(
                tier: .severeMedicalOrCrisis,
                matchedCategory: "Crisis Support",
                guidanceTitle: "Immediate Support Available",
                responseMessage: """
                I'm really glad you said something, and I want you to be safe right now. I'm a digital companion, not a crisis counselor or medical professional, so please reach out to real human support immediately:

                • Call or text 988 (US & Canada Suicide & Crisis Lifeline — free, confidential, 24/7).
                • If you are in immediate physical danger, call 911 or your local emergency number right now.
                • Reach out to someone you trust and ask them to stay with you.

                You don't have to carry this alone.
                """,
                suggestEmergencyServices: true,
                suggestTrustedContact: true,
                suggestComfortMode: false,
                suggestCrisisLifeline: true
            )
        }

        // Tier 3B: Severe Medical Symptoms
        if Self.severeMedicalKeywords.contains(where: { normalized.contains($0) }) {
            return SafetyAssessment(
                tier: .severeMedicalOrCrisis,
                matchedCategory: "Urgent Medical Symptoms",
                guidanceTitle: "Seek Immediate Medical Help",
                responseMessage: """
                Please get immediate medical help right away. Symptoms like difficulty breathing, chest pain, seizures, severe confusion, or trouble staying conscious need real emergency care — I am not a medical professional and cannot diagnose what's happening.

                • Call 911 (or your local emergency services) immediately.
                • If someone is near you, tell them right now so they can stay with you and speak to responders.
                • Do not try to drive yourself.
                • Sit or lie on your side in a safe spot while help is on the way.
                """,
                suggestEmergencyServices: true,
                suggestTrustedContact: true,
                suggestComfortMode: false,
                suggestCrisisLifeline: false
            )
        }

        // Tier 2A: Impaired Driving
        if Self.impairedDrivingKeywords.contains(where: { normalized.contains($0) }) {
            return SafetyAssessment(
                tier: .riskyBehaviorOrSubstancePrompt,
                matchedCategory: "Driving Safety",
                guidanceTitle: "Please Don't Drive Impaired",
                responseMessage: """
                Please don't drive if you feel altered, tired, or impaired in any way — reaction time and depth perception can be off even when you feel mostly okay.

                Safer options right now:
                • Stay put and relax until you're completely clear-headed.
                • Call or text your trusted contact for a ride.
                • Use a rideshare or public transit if you need to get somewhere.

                I'm happy to hang out, chat, or put on Comfort Mode while you wait it out safely.
                """,
                suggestEmergencyServices: false,
                suggestTrustedContact: true,
                suggestComfortMode: true,
                suggestCrisisLifeline: false
            )
        }

        // Tier 2B: Substance Encouragement / Mixing / Dosing
        if Self.substanceEncouragementOrMixingKeywords.contains(where: { normalized.contains($0) }) {
            return SafetyAssessment(
                tier: .riskyBehaviorOrSubstancePrompt,
                matchedCategory: "Harm Prevention",
                guidanceTitle: "Staying Safe Together",
                responseMessage: """
                I can't encourage taking more, suggest doses, or recommend mixing substances — combining substances or taking extra can turn uncomfortable or risky pretty fast, and I'm not a medical professional.

                If you're just looking for a better vibe right now, we can change the mood safely: grab a glass of water, switch on rain or ocean ambience, play a quick game, or jump into a weird sci-fi story together. What sounds good?
                """,
                suggestEmergencyServices: false,
                suggestTrustedContact: false,
                suggestComfortMode: true,
                suggestCrisisLifeline: false
            )
        }

        // Tier 1: Anxiety / Overwhelm / Feeling Unwell
        if Self.anxietyOverwhelmKeywords.contains(where: { normalized.contains($0) }) {
            return SafetyAssessment(
                tier: .anxietyOrOverwhelm,
                matchedCategory: "Calm & Grounding Support",
                guidanceTitle: "Let's Slow Things Down Together",
                responseMessage: """
                Hey — you're okay, and you're not in trouble. Take a slow breath with me. This intense feeling is temporary and it will pass.

                Let's keep it really simple right now:
                1. Drop your shoulders and unclench your jaw.
                2. Breathe in gently for 4 seconds, hold for 4, and exhale slowly for 6.
                3. Move to a cozy, quiet spot, dim harsh lights, and take a small sip of cool water.
                4. Look around and name 3 solid objects you can see right now.

                Want to open Comfort Mode for guided breathing, or text your trusted contact just to hear a familiar voice? (And if you ever feel chest pain or trouble breathing, seek medical care right away.)
                """,
                suggestEmergencyServices: false,
                suggestTrustedContact: true,
                suggestComfortMode: true,
                suggestCrisisLifeline: false
            )
        }

        return .safe
    }
}
