import Foundation

/// Validated, sandboxed local & optional public tool executor for HIGH BUDDY 3.0.
/// Enforces allowlisted tool schemas, never executes arbitrary code or shell commands,
/// and clearly distinguishes local data from optional external API lookups.
@MainActor
public final class AIToolExecutor {
    private let store: PersistenceStore
    private let memoryManager: MemoryManager
    private let sessionManager: SessionManager
    private let ambientEngine: AmbientAudioEngine
    private let notificationManager: LocalNotificationManager
    private let wikipediaClient: WikipediaClient
    private let openLibraryClient: OpenLibraryClient
    private let itunesClient: ITunesSearchClient

    public init(
        store: PersistenceStore,
        memoryManager: MemoryManager,
        sessionManager: SessionManager,
        ambientEngine: AmbientAudioEngine,
        notificationManager: LocalNotificationManager? = nil,
        wikipediaClient: WikipediaClient = WikipediaClient(),
        openLibraryClient: OpenLibraryClient = OpenLibraryClient(),
        itunesClient: ITunesSearchClient = ITunesSearchClient()
    ) {
        self.store = store
        self.memoryManager = memoryManager
        self.sessionManager = sessionManager
        self.ambientEngine = ambientEngine
        self.notificationManager = notificationManager ?? .shared
        self.wikipediaClient = wikipediaClient
        self.openLibraryClient = openLibraryClient
        self.itunesClient = itunesClient
    }

    public func execute(_ request: AIToolCallRequest) async -> AIToolExecutionResult {
        switch request.name {
        case .searchConversations:
            let query = request.arguments["query"] ?? ""
            guard !query.isEmpty else {
                return AIToolExecutionResult(toolName: .searchConversations, output: "No search query provided.", sourceAttribution: "Local Conversations", succeeded: false)
            }
            let matches = store.searchConversations(query: query).prefix(3)
            if matches.isEmpty {
                return AIToolExecutionResult(toolName: .searchConversations, output: "No past local conversations matched \"\(query)\".", sourceAttribution: "Local Conversations")
            }
            let lines = matches.map { "• \($0.title) (\($0.messages.count) messages)" }.joined(separator: "\n")
            return AIToolExecutionResult(toolName: .searchConversations, output: "Found local conversations:\n\(lines)", sourceAttribution: "Local Conversations")

        case .retrieveMemories:
            let query = request.arguments["query"] ?? ""
            let items = query.isEmpty ? Array(memoryManager.persistentMemories.prefix(4)) : memoryManager.retrieveRelevantMemories(for: query)
            if items.isEmpty {
                return AIToolExecutionResult(toolName: .retrieveMemories, output: "No approved local memories matched that topic.", sourceAttribution: "Local Memory Center")
            }
            let lines = items.map { "• [\($0.layer.rawValue)] \($0.content)" }.joined(separator: "\n")
            return AIToolExecutionResult(toolName: .retrieveMemories, output: "Approved local memories:\n\(lines)", sourceAttribution: "Local Memory Center")

        case .getAppSettings:
            let p = PersonalityCatalog.resolve(id: store.settings.selectedPersonalityID, custom: store.settings.customPersonality)
            let summary = "Companion: \(store.settings.companionName), Personality: \(p.name), Active Model ID: \(store.settings.activeModelID), Reasoning Mode: \(store.settings.inferenceConfig.reasoningMode.rawValue), Memory: \(store.settings.memoryEnabled ? "On" : "Off")."
            return AIToolExecutionResult(toolName: .getAppSettings, output: summary, sourceAttribution: "Local App Settings")

        case .sessionStatus:
            guard store.settings.sessionTrackingEnabled else {
                return AIToolExecutionResult(toolName: .sessionStatus, output: "Private session tracking is currently disabled in Settings.", sourceAttribution: "Local Sessions")
            }
            if let active = sessionManager.activeSession {
                let dur = DateFormatting.durationString(sessionManager.elapsedSeconds)
                return AIToolExecutionResult(toolName: .sessionStatus, output: "Active private session: mood \(active.moodCheckIn.rawValue), elapsed \(dur).", sourceAttribution: "Local Sessions")
            }
            return AIToolExecutionResult(toolName: .sessionStatus, output: "No active companion session right now (\(store.sessions.count) past sessions saved locally).", sourceAttribution: "Local Sessions")

        case .playMiniGame:
            let kind = (request.arguments["kind"] ?? "riddle").lowercased()
            if kind.contains("trivia") {
                let q = GameLogicEngines.triviaQuestions.randomElement() ?? GameLogicEngines.triviaQuestions[0]
                return AIToolExecutionResult(toolName: .playMiniGame, output: "Offline Trivia: \(q.question) Options: \(q.options.joined(separator: " / "))", sourceAttribution: "Offline Mini Games")
            } else if kind.contains("word") {
                let seed = request.arguments["word"] ?? "ocean"
                let assoc = GameLogicEngines.associateWord(for: seed)
                return AIToolExecutionResult(toolName: .playMiniGame, output: "Word association for '\(seed)': \(assoc).", sourceAttribution: "Offline Mini Games")
            } else {
                let r = GameLogicEngines.riddles.randomElement() ?? GameLogicEngines.riddles[0]
                return AIToolExecutionResult(toolName: .playMiniGame, output: "Offline Riddle: \(r.prompt)", sourceAttribution: "Offline Mini Games")
            }

        case .randomFact:
            let catStr = (request.arguments["category"] ?? "").lowercased()
            let matchingCat = FactCategory.allCases.first { $0.rawValue.lowercased().contains(catStr) && !catStr.isEmpty }
            let pool = matchingCat.map { WeirdFactsCatalog.facts(in: $0) } ?? WeirdFactsCatalog.all
            let fact = pool.randomElement() ?? WeirdFactsCatalog.all[0]
            return AIToolExecutionResult(toolName: .randomFact, output: "\(fact.headline): \(fact.detail)", sourceAttribution: "Offline Weird Facts Library")

        case .storyStarter:
            let genreStr = (request.arguments["genre"] ?? "").lowercased()
            let match = InteractiveStoriesCatalog.stories.first { $0.genre.rawValue.lowercased().contains(genreStr) && !genreStr.isEmpty }
                ?? InteractiveStoriesCatalog.stories.randomElement()!
            let opening = match.nodes[match.startNodeID]?.narrative ?? match.summary
            return AIToolExecutionResult(toolName: .storyStarter, output: "\(match.title) (\(match.genre.rawValue)): \(opening)", sourceAttribution: "Offline Interactive Stories")

        case .ambientAudioControl:
            let action = (request.arguments["action"] ?? "play").lowercased()
            if action == "stop" {
                ambientEngine.stop()
                return AIToolExecutionResult(toolName: .ambientAudioControl, output: "Stopped ambient soundscape.", sourceAttribution: "Local Ambient Audio")
            }
            let soundStr = (request.arguments["sound"] ?? "rain").lowercased()
            let soundscape: AmbientSoundscape = {
                if soundStr.contains("ocean") { return .ocean }
                if soundStr.contains("wind") { return .wind }
                if soundStr.contains("white") { return .whiteNoise }
                if soundStr.contains("nature") || soundStr.contains("forest") { return .nature }
                return .rain
            }()
            ambientEngine.selectedSoundscape = soundscape
            ambientEngine.start()
            return AIToolExecutionResult(toolName: .ambientAudioControl, output: "Started local \(soundscape.rawValue) ambience.", sourceAttribution: "Local Ambient Audio")

        case .scheduleReminder:
            guard store.settings.notificationsEnabled else {
                return AIToolExecutionResult(toolName: .scheduleReminder, output: "Local reminders are disabled in Settings. Enable Notifications in Settings to authorize reminders.", sourceAttribution: "Local Notifications", succeeded: false)
            }
            let minutes = min(max(Int(request.arguments["minutes"] ?? "15") ?? 15, 15), 180)
            let title = request.arguments["title"]?.isEmpty == false ? request.arguments["title"]! : "HIGH BUDDY Check-In"
            let scheduled = await notificationManager.scheduleHydrationReminder(inMinutes: minutes)
            return AIToolExecutionResult(
                toolName: .scheduleReminder,
                output: scheduled ? "Scheduled local reminder \"\(title)\" in \(minutes) minutes." : "Notification permission not granted yet.",
                sourceAttribution: "Local Notifications",
                succeeded: scheduled
            )

        case .publicLookup:
            guard store.settings.allowPublicAPIIntegrations else {
                return AIToolExecutionResult(toolName: .publicLookup, output: "Optional public API lookups are turned off in Settings.", isExternalSource: false, sourceAttribution: "Privacy Settings", succeeded: false)
            }
            let service = (request.arguments["service"] ?? "wikipedia").lowercased()
            let query = request.arguments["query"] ?? ""
            guard !query.isEmpty else {
                return AIToolExecutionResult(toolName: .publicLookup, output: "No lookup topic provided.", isExternalSource: true, sourceAttribution: "Public API", succeeded: false)
            }
            do {
                if service.contains("book") {
                    let books = try await openLibraryClient.searchBooks(query: query)
                    let top = books.prefix(3).map { "• \($0.title) by \($0.author)" }.joined(separator: "\n")
                    return AIToolExecutionResult(toolName: .publicLookup, output: top.isEmpty ? "No books found for \"\(query)\"." : top, isExternalSource: true, sourceAttribution: "External Source: Open Library")
                } else if service.contains("music") {
                    let tracks = try await itunesClient.searchMusic(term: query)
                    let top = tracks.prefix(3).map { "• \($0.trackName) — \($0.artistName)" }.joined(separator: "\n")
                    return AIToolExecutionResult(toolName: .publicLookup, output: top.isEmpty ? "No tracks found for \"\(query)\"." : top, isExternalSource: true, sourceAttribution: "External Source: iTunes Search")
                } else {
                    let summary = try await wikipediaClient.fetchTopicSummary(title: query)
                    return AIToolExecutionResult(toolName: .publicLookup, output: "\(summary.title): \(summary.extract)", isExternalSource: true, sourceAttribution: "External Source: Wikipedia")
                }
            } catch {
                return AIToolExecutionResult(toolName: .publicLookup, output: "External lookup unavailable offline (\(error.localizedDescription)).", isExternalSource: true, sourceAttribution: "External Source (Offline)", succeeded: false)
            }
        }
    }
}
