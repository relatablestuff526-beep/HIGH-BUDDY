import Foundation

public enum AppAppearanceMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case darkOLED = "Dark OLED"
    case light = "Light"
    case system = "System"

    public var id: String { rawValue }
}

public enum AccentPalette: String, CaseIterable, Codable, Identifiable, Sendable {
    case auroraViolet = "Aurora Violet"
    case emeraldPulse = "Emerald Pulse"
    case cyanNebula = "Cyan Nebula"
    case twilightPrism = "Twilight Prism"

    public var id: String { rawValue }
}

public enum CompanionAppearanceStyle: String, CaseIterable, Codable, Identifiable, Sendable {
    case orb = "Luminous Orb"
    case nebula = "Nebula Core"
    case prism = "Crystal Prism"
    case cloud = "Soft Cloud"

    public var id: String { rawValue }
}

public enum AnimationIntensity: String, CaseIterable, Codable, Identifiable, Sendable {
    case full = "Full"
    case gentle = "Gentle"
    case minimal = "Minimal"

    public var id: String { rawValue }

    public var scaleFactor: Double {
        switch self {
        case .full: return 1.0
        case .gentle: return 0.55
        case .minimal: return 0.15
        }
    }
}

public enum DefaultConversationMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case text = "Text Chat"
    case voice = "Voice Companion"

    public var id: String { rawValue }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var hasCompletedOnboarding: Bool
    public var companionName: String
    public var companionAppearance: CompanionAppearanceStyle
    public var selectedPersonalityID: String
    public var selectedVoiceIdentifier: String
    public var voiceSpeakingRate: Float
    public var appearanceMode: AppAppearanceMode
    public var accentPalette: AccentPalette
    public var animationIntensity: AnimationIntensity
    public var hapticsEnabled: Bool
    public var soundEffectsEnabled: Bool
    public var notificationsEnabled: Bool
    public var sessionTrackingEnabled: Bool
    public var biometricLockEnabled: Bool
    public var defaultConversationMode: DefaultConversationMode
    public var handsFreeVoiceEnabled: Bool
    public var reducedSensoryComfortDefault: Bool
    public var allowPublicAPIIntegrations: Bool
    public var trustedContact: TrustedContact
    public var customPersonality: CompanionPersonality

    public init(
        hasCompletedOnboarding: Bool = false,
        companionName: String = "Buddy",
        companionAppearance: CompanionAppearanceStyle = .orb,
        selectedPersonalityID: String = BuiltInPersonality.buddy.rawValue,
        selectedVoiceIdentifier: String = "",
        voiceSpeakingRate: Float = 0.49,
        appearanceMode: AppAppearanceMode = .darkOLED,
        accentPalette: AccentPalette = .auroraViolet,
        animationIntensity: AnimationIntensity = .full,
        hapticsEnabled: Bool = true,
        soundEffectsEnabled: Bool = true,
        notificationsEnabled: Bool = false,
        sessionTrackingEnabled: Bool = true,
        biometricLockEnabled: Bool = false,
        defaultConversationMode: DefaultConversationMode = .text,
        handsFreeVoiceEnabled: Bool = false,
        reducedSensoryComfortDefault: Bool = false,
        allowPublicAPIIntegrations: Bool = true,
        trustedContact: TrustedContact = TrustedContact(),
        customPersonality: CompanionPersonality = CompanionPersonality(
            id: BuiltInPersonality.custom.rawValue,
            name: "Custom Buddy",
            tagline: "Tuned exactly to your vibe",
            description: "Your personalized blend of humor, warmth, curiosity, and pacing.",
            sfSymbol: "slider.horizontal.3",
            accentHex: "8B5CF6",
            humor: 0.65,
            energy: 0.55,
            formality: 0.25,
            curiosity: 0.75,
            responseLength: .balanced,
            preferredVoiceIdentifier: nil,
            speakingRate: 0.49,
            isCustom: true
        )
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.companionName = companionName
        self.companionAppearance = companionAppearance
        self.selectedPersonalityID = selectedPersonalityID
        self.selectedVoiceIdentifier = selectedVoiceIdentifier
        self.voiceSpeakingRate = voiceSpeakingRate
        self.appearanceMode = appearanceMode
        self.accentPalette = accentPalette
        self.animationIntensity = animationIntensity
        self.hapticsEnabled = hapticsEnabled
        self.soundEffectsEnabled = soundEffectsEnabled
        self.notificationsEnabled = notificationsEnabled
        self.sessionTrackingEnabled = sessionTrackingEnabled
        self.biometricLockEnabled = biometricLockEnabled
        self.defaultConversationMode = defaultConversationMode
        self.handsFreeVoiceEnabled = handsFreeVoiceEnabled
        self.reducedSensoryComfortDefault = reducedSensoryComfortDefault
        self.allowPublicAPIIntegrations = allowPublicAPIIntegrations
        self.trustedContact = trustedContact
        self.customPersonality = customPersonality
    }
}
