import SwiftUI

public struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @ObservedObject public var container: AppContainer
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var router: AppRouter
    @ObservedObject public var biometricAuth: BiometricAuthService
    @ObservedObject public var modelManager: AIModelManager
    @ObservedObject public var memoryManager: MemoryManager

    public init(container: AppContainer) {
        self.container = container
        self.store = container.store
        self.router = container.router
        self.biometricAuth = container.biometricAuth
        self.modelManager = container.modelManager
        self.memoryManager = container.memoryManager
    }

    private var preferredScheme: ColorScheme? {
        switch store.settings.appearanceMode {
        case .darkOLED: return .dark
        case .light: return .light
        case .system: return nil
        }
    }

    public var body: some View {
        ZStack {
            if !store.settings.hasCompletedOnboarding {
                OnboardingView(store: store)
            } else {
                mainTabView
            }

            if biometricAuth.isLocked && store.settings.biometricLockEnabled {
                BiometricLockOverlay(biometricAuth: biometricAuth, palette: store.settings.accentPalette)
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(preferredScheme)
        .tint(HBTheme.primaryAccent(for: store.settings.accentPalette))
        .onOpenURL { url in
            if let destination = DeepLinkDestination.parse(url: url) {
                handleNavigation(destination)
            }
        }
        .onChange(of: router.pendingChatPrompt) { _, newPrompt in
            guard let prompt = newPrompt, !prompt.isEmpty else { return }
            router.pendingChatPrompt = nil
            container.conversationViewModel.startNewConversation(initialPrompt: prompt)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                biometricAuth.lockIfEnabled(store.settings.biometricLockEnabled)
                container.syncSharedWidgetData()
                if store.settings.autoUnloadOnBackground {
                    Task {
                        await container.unloadActiveModel()
                    }
                }
            } else if phase == .active {
                container.performanceMonitor.refresh()
                container.modelManager.scanInstalledAndIncompleteModels()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .highBuddyDeepLink)) { note in
            if let dest = note.object as? DeepLinkDestination {
                handleNavigation(dest)
            }
        }
        .fullScreenCover(isPresented: $router.showVoiceModal) {
            VoiceCompanionView(
                viewModel: container.voiceViewModel,
                activeModelLabel: container.activeModelBadgeLabel
            ) {
                router.selectedTab = .chat
            }
        }
        .sheet(isPresented: $router.showModelLibrarySheet) {
            NavigationStack {
                ModelLibraryView(
                    modelManager: container.modelManager,
                    performanceMonitor: container.performanceMonitor,
                    store: store,
                    benchmarkHistoryStore: container.benchmarkHistoryStore,
                    modelLoadState: container.modelLoadState,
                    onPreloadActiveModel: { await container.preloadActiveModel() },
                    onUnloadActiveModel: { await container.unloadActiveModel() },
                    onSelectModel: { id in await container.selectModel(id: id) },
                    onRunStrictBenchmark: { providerID, modelID, runs, progress in
                        await container.runStrictBenchmark(
                            providerID: providerID,
                            modelID: modelID,
                            runsPerPrompt: runs,
                            onProgress: progress
                        )
                    }
                )
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Done") { router.showModelLibrarySheet = false }
                    }
                }
            }
        }
        .sheet(isPresented: $router.showMemoryCenterSheet) {
            NavigationStack {
                MemoryCenterView(memoryManager: container.memoryManager, store: store)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Done") { router.showMemoryCenterSheet = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $router.showSafetySheet) {
            NavigationStack {
                SafetyCompanionView(store: store) {
                    router.showSafetySheet = false
                    router.selectedTab = .comfort
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { router.showSafetySheet = false }
                    }
                }
            }
        }
        .sheet(isPresented: $router.showSessionsSheet) {
            NavigationStack {
                SessionsView(sessionManager: container.sessionManager, store: store)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { router.showSessionsSheet = false }
                        }
                    }
            }
        }
        .sheet(isPresented: $router.showAmbientSheet) {
            NavigationStack {
                AmbientExperienceView(audioEngine: container.ambientEngine, store: store)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { router.showAmbientSheet = false }
                        }
                    }
            }
        }
    }

    private var mainTabView: some View {
        TabView(selection: $router.selectedTab) {
            NavigationStack {
                HomeDashboardView(
                    store: store,
                    companionState: container.companionState,
                    sessionManager: container.sessionManager,
                    activeModelName: container.activeModelBadgeLabel,
                    modelLoadState: container.modelLoadState,
                    onOpenChat: { prompt in
                        if let prompt {
                            container.conversationViewModel.startNewConversation(initialPrompt: prompt)
                        }
                        router.selectedTab = .chat
                    },
                    onOpenVoice: { router.showVoiceModal = true },
                    onOpenComfort: { router.selectedTab = .comfort },
                    onOpenEntertainment: { router.selectedTab = .entertainment },
                    onOpenSafety: { router.showSafetySheet = true },
                    onOpenSessions: { router.showSessionsSheet = true },
                    onOpenAmbient: { router.showAmbientSheet = true },
                    onOpenModelLibrary: { router.showModelLibrarySheet = true }
                )
                .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem {
                Label("Home", systemImage: "sparkles")
            }
            .tag(AppTab.home)

            ChatView(
                viewModel: container.conversationViewModel,
                speechService: container.speechSynthesis,
                activeModelLabel: container.activeModelBadgeLabel,
                onOpenVoice: { router.showVoiceModal = true },
                onOpenModelLibrary: { router.showModelLibrarySheet = true },
                onOpenSafety: { router.showSafetySheet = true }
            )
            .tabItem {
                Label("Chat", systemImage: "bubble.left.and.bubble.right.fill")
            }
            .tag(AppTab.chat)

            NavigationStack {
                EntertainmentCenterView(
                    store: store,
                    ambientEngine: container.ambientEngine,
                    onDiscussInChat: { prompt in
                        container.conversationViewModel.startNewConversation(initialPrompt: prompt)
                        router.selectedTab = .chat
                    }
                )
            }
            .tabItem {
                Label("Fun", systemImage: "gamecontroller.fill")
            }
            .tag(AppTab.entertainment)

            NavigationStack {
                ComfortModeView(
                    store: store,
                    conversationViewModel: container.conversationViewModel,
                    ambientEngine: container.ambientEngine,
                    onOpenCalmChat: {
                        container.conversationViewModel.startNewConversation(
                            initialPrompt: "Hey, I'd like a calm, gentle conversation right now.",
                            personalityID: BuiltInPersonality.supportiveBuddy.rawValue
                        )
                        router.selectedTab = .chat
                    },
                    onOpenSafety: { router.showSafetySheet = true }
                )
            }
            .tabItem {
                Label("Comfort", systemImage: "leaf.fill")
            }
            .tag(AppTab.comfort)

            NavigationStack {
                SettingsView(
                    store: store,
                    biometricAuth: biometricAuth,
                    providerRegistry: container.providerRegistry,
                    activeModelName: container.activeModelBadgeLabel,
                    memoryCount: memoryManager.persistentMemories.count,
                    performanceMonitor: container.performanceMonitor,
                    onOpenModelLibrary: { router.showModelLibrarySheet = true },
                    onOpenMemoryCenter: { router.showMemoryCenterSheet = true },
                    onDidWipeAllData: {
                        container.memoryManager.clearSessionMemories()
                        container.memoryManager.refreshPersistentMemories()
                    }
                )
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .tag(AppTab.settings)
        }
    }

    private func handleNavigation(_ destination: DeepLinkDestination) {
        if !store.settings.hasCompletedOnboarding {
            store.settings.hasCompletedOnboarding = true
        }
        router.navigate(to: destination)
    }
}

public extension Notification.Name {
    static let highBuddyDeepLink = Notification.Name("com.highbuddy.app.deeplink")
}
