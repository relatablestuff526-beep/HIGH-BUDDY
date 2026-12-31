import SwiftUI
import SwiftData

@main
public struct HighBuddyApp: App {
    @StateObject private var container: AppContainer

    public init() {
        let isUITesting = CommandLine.arguments.contains("-UITesting")
        let appContainer = AppContainer(inMemory: isUITesting)
        if isUITesting {
            appContainer.store.settings.animationIntensity = .minimal
            if CommandLine.arguments.contains("-SkipOnboarding") {
                appContainer.store.settings.hasCompletedOnboarding = true
            }
        }
        if appContainer.store.settings.biometricLockEnabled && !isUITesting {
            appContainer.biometricAuth.lockIfEnabled(true)
        }
        _container = StateObject(wrappedValue: appContainer)
    }

    public var body: some Scene {
        WindowGroup {
            RootView(container: container)
                .modelContainer(container.store.container)
        }
    }
}
