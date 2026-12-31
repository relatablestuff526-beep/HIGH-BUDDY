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

public enum AIProviderPreference: String, CaseIterable, Codable, Identifiable, Sendable {
    case llamaCppPrimary = "Local LLM (llama.cpp)"
    case appleFoundationOptional = "Apple Foundation Models (Optional)"
    case liteRTOptional = "LiteRT-LM (Modular)"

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

    // HIGH BUDDY 3.0 Local AI, Reasoning, Tool Calling & Memory Settings
    public var providerPreference: AIProviderPreference
    public var activeModelID: String
    public var inferenceConfig: AIInferenceConfiguration
    public var memoryEnabled: Bool
    public var autoSummarizeLongChats: Bool
    public var autoUnloadOnBackground: Bool
    public var streamingVoiceSpeechEnabled: Bool
    public var toolCallingEnabled: Bool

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
            description: "Your personalized blend of humor, warmth, curiosity, creativity, initiative, enthusiasm, and pacing.",
            sfSymbol: "slider.horizontal.3",
            accentHex: "8B5CF6",
            humor: 0.65,
            energy: 0.55,
            formality: 0.25,
            curiosity: 0.75,
            conversationalEnthusiasm: 0.65,
            personalityIntensity: 0.80,
            creativity: 0.68,
            emotionalWarmth: 0.78,
            conversationalInitiative: 0.62,
            responseLength: .balanced,
            preferredVoiceIdentifier: nil,
            speakingRate: 0.49,
            isCustom: true
        ),
        providerPreference: AIProviderPreference = .llamaCppPrimary,
        activeModelID: String = AIModelRegistry.flagshipModelID,
        inferenceConfig: AIInferenceConfiguration = .default,
        memoryEnabled: Bool = true,
        autoSummarizeLongChats: Bool = true,
        autoUnloadOnBackground: Bool = true,
        streamingVoiceSpeechEnabled: Bool = true,
        toolCallingEnabled: Bool = true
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
        self.providerPreference = providerPreference
        self.activeModelID = activeModelID
        self.inferenceConfig = inferenceConfig
        self.memoryEnabled = memoryEnabled
        self.autoSummarizeLongChats = autoSummarizeLongChats
        self.autoUnloadOnBackground = autoUnloadOnBackground
        self.streamingVoiceSpeechEnabled = streamingVoiceSpeechEnabled
        self.toolCallingEnabled = toolCallingEnabled
    }

    enum CodingKeys: String, CodingKey {
        case hasCompletedOnboarding, companionName, companionAppearance, selectedPersonalityID
        case selectedVoiceIdentifier, voiceSpeakingRate, appearanceMode, accentPalette
        case animationIntensity, hapticsEnabled, soundEffectsEnabled, notificationsEnabled
        case sessionTrackingEnabled, biometricLockEnabled, defaultConversationMode
        case handsFreeVoiceEnabled, reducedSensoryComfortDefault, allowPublicAPIIntegrations
        case trustedContact, customPersonality
        case providerPreference, activeModelID, inferenceConfig, memoryEnabled
        case autoSummarizeLongChats, autoUnloadOnBackground, streamingVoiceSpeechEnabled
        case toolCallingEnabled
    }

    public init(from decoder: Decoder) throws {
        let defaults = AppSettings()
        let c = try decoder.container(keyedBy: CodingKeys.self)
        hasCompletedOnboarding = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding) ?? defaults.hasCompletedOnboarding
        companionName = try c.decodeIfPresent(String.self, forKey: .companionName) ?? defaults.companionName
        companionAppearance = try c.decodeIfPresent(CompanionAppearanceStyle.self, forKey: .companionAppearance) ?? defaults.companionAppearance
        selectedPersonalityID = try c.decodeIfPresent(String.self, forKey: .selectedPersonalityID) ?? defaults.selectedPersonalityID
        selectedVoiceIdentifier = try c.decodeIfPresent(String.self, forKey: .selectedVoiceIdentifier) ?? defaults.selectedVoiceIdentifier
        voiceSpeakingRate = try c.decodeIfPresent(Float.self, forKey: .voiceSpeakingRate) ?? defaults.voiceSpeakingRate
        appearanceMode = try c.decodeIfPresent(AppAppearanceMode.self, forKey: .appearanceMode) ?? defaults.appearanceMode
        accentPalette = try c.decodeIfPresent(AccentPalette.self, forKey: .accentPalette) ?? defaults.accentPalette
        animationIntensity = try c.decodeIfPresent(AnimationIntensity.self, forKey: .animationIntensity) ?? defaults.animationIntensity
        hapticsEnabled = try c.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? defaults.hapticsEnabled
        soundEffectsEnabled = try c.decodeIfPresent(Bool.self, forKey: .soundEffectsEnabled) ?? defaults.soundEffectsEnabled
        notificationsEnabled = try c.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? defaults.notificationsEnabled
        sessionTrackingEnabled = try c.decodeIfPresent(Bool.self, forKey: .sessionTrackingEnabled) ?? defaults.sessionTrackingEnabled
        biometricLockEnabled = try c.decodeIfPresent(Bool.self, forKey: .biometricLockEnabled) ?? defaults.biometricLockEnabled
        defaultConversationMode = try c.decodeIfPresent(DefaultConversationMode.self, forKey: .defaultConversationMode) ?? defaults.defaultConversationMode
        handsFreeVoiceEnabled = try c.decodeIfPresent(Bool.self, forKey: .handsFreeVoiceEnabled) ?? defaults.handsFreeVoiceEnabled
        reducedSensoryComfortDefault = try c.decodeIfPresent(Bool.self, forKey: .reducedSensoryComfortDefault) ?? defaults.reducedSensoryComfortDefault
        allowPublicAPIIntegrations = try c.decodeIfPresent(Bool.self, forKey: .allowPublicAPIIntegrations) ?? defaults.allowPublicAPIIntegrations
        trustedContact = try c.decodeIfPresent(TrustedContact.self, forKey: .trustedContact) ?? defaults.trustedContact
        customPersonality = try c.decodeIfPresent(CompanionPersonality.self, forKey: .customPersonality) ?? defaults.customPersonality
        providerPreference = try c.decodeIfPresent(AIProviderPreference.self, forKey: .providerPreference) ?? defaults.providerPreference
        activeModelID = try c.decodeIfPresent(String.self, forKey: .activeModelID) ?? defaults.activeModelID
        inferenceConfig = try c.decodeIfPresent(AIInferenceConfiguration.self, forKey: .inferenceConfig) ?? defaults.inferenceConfig
        memoryEnabled = try c.decodeIfPresent(Bool.self, forKey: .memoryEnabled) ?? defaults.memoryEnabled
        autoSummarizeLongChats = try c.decodeIfPresent(Bool.self, forKey: .autoSummarizeLongChats) ?? defaults.autoSummarizeLongChats
        autoUnloadOnBackground = try c.decodeIfPresent(Bool.self, forKey: .autoUnloadOnBackground) ?? defaults.autoUnloadOnBackground
        streamingVoiceSpeechEnabled = try c.decodeIfPresent(Bool.self, forKey: .streamingVoiceSpeechEnabled) ?? defaults.streamingVoiceSpeechEnabled
        toolCallingEnabled = try c.decodeIfPresent(Bool.self, forKey: .toolCallingEnabled) ?? defaults.toolCallingEnabled
    }
}
