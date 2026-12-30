import Foundation

/// Transparent registry managing on-device AI providers with automatic graceful fallback.
public final class AIProviderRegistry: Sendable {
    public let providers: [any AIProvider]

    public init(providers: [any AIProvider] = [
        FoundationModelsProvider(),
        NaturalLanguageOnDeviceProvider()
    ]) {
        self.providers = providers
    }

    public var activePrimaryProvider: any AIProvider {
        providers.first { $0.availability.isAvailable } ?? NaturalLanguageOnDeviceProvider()
    }

    public func statusSummaries() -> [(name: String, available: Bool, detail: String)] {
        providers.map { provider in
            (provider.displayName, provider.availability.isAvailable, provider.availability.statusText)
        }
    }
}
