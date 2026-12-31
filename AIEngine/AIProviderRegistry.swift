import Foundation

/// Registry ordering local AI providers for HIGH BUDDY 2.0:
/// 1. Local Open-Weight LLM via llama.cpp + Metal (DEFAULT PRIMARY)
/// 2. Optional Apple Foundation Models (secondary / opt-in only)
/// 3. Optional LiteRT-LM (modular extensible provider)
/// 4. On-Device Apple NaturalLanguage fallback (always available when no GGUF is loaded)
public final class AIProviderRegistry: Sendable {
    public let llamaCppProvider: LlamaCppProvider?
    public let appleFoundationProvider: AppleFoundationProvider
    public let liteRTProvider: LiteRTProvider
    public let nlpFallbackProvider: NaturalLanguageOnDeviceProvider

    public init(
        llamaCppProvider: LlamaCppProvider? = nil,
        appleFoundationProvider: AppleFoundationProvider = AppleFoundationProvider(),
        liteRTProvider: LiteRTProvider = LiteRTProvider(),
        nlpFallbackProvider: NaturalLanguageOnDeviceProvider = NaturalLanguageOnDeviceProvider()
    ) {
        self.llamaCppProvider = llamaCppProvider
        self.appleFoundationProvider = appleFoundationProvider
        self.liteRTProvider = liteRTProvider
        self.nlpFallbackProvider = nlpFallbackProvider
    }

    public var providers: [any AIProvider] {
        var list: [any AIProvider] = []
        if let llamaCppProvider {
            list.append(llamaCppProvider)
        }
        list.append(appleFoundationProvider)
        list.append(liteRTProvider)
        list.append(nlpFallbackProvider)
        return list
    }

    public func orderedProviders(preference: AIProviderPreference) -> [any AIProvider] {
        switch preference {
        case .llamaCppPrimary:
            return providers
        case .appleFoundationOptional:
            var list: [any AIProvider] = [appleFoundationProvider]
            if let llamaCppProvider { list.append(llamaCppProvider) }
            list.append(liteRTProvider)
            list.append(nlpFallbackProvider)
            return list
        case .liteRTOptional:
            var list: [any AIProvider] = [liteRTProvider]
            if let llamaCppProvider { list.append(llamaCppProvider) }
            list.append(appleFoundationProvider)
            list.append(nlpFallbackProvider)
            return list
        }
    }

    public func statusSummaries() -> [(name: String, available: Bool, detail: String)] {
        providers.map { provider in
            (provider.displayName, provider.availability.isAvailable, provider.availability.statusText)
        }
    }

    public func cancelAllActiveGenerations() async {
        for provider in providers {
            await provider.cancelActiveGeneration()
        }
    }

    public func unloadAllModels() async {
        for provider in providers {
            await provider.unloadResources()
        }
    }
}
