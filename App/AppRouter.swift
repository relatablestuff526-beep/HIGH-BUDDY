import Foundation
import SwiftUI

public enum AppTab: Int, Hashable, CaseIterable, Sendable {
    case home
    case chat
    case entertainment
    case comfort
    case settings
}

public enum DeepLinkDestination: Equatable, Sendable {
    case home
    case chat(prompt: String?)
    case voice
    case comfort
    case entertainment
    case safety
    case sessions
    case ambient
    case randomQuestion
    case models
    case memory

    public static func parse(url: URL) -> DeepLinkDestination? {
        guard url.scheme?.lowercased() == "highbuddy" else { return nil }
        let host = url.host?.lowercased() ?? ""
        switch host {
        case "chat":
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let prompt = components?.queryItems?.first(where: { $0.name == "prompt" })?.value
            return .chat(prompt: prompt)
        case "voice":
            return .voice
        case "comfort":
            return .comfort
        case "entertainment":
            return .entertainment
        case "safety":
            return .safety
        case "sessions":
            return .sessions
        case "ambient":
            return .ambient
        case "question":
            return .randomQuestion
        case "models":
            return .models
        case "memory":
            return .memory
        default:
            return .home
        }
    }
}

@MainActor
public final class AppRouter: ObservableObject {
    @Published public var selectedTab: AppTab = .home
    @Published public var showVoiceModal: Bool = false
    @Published public var showSafetySheet: Bool = false
    @Published public var showSessionsSheet: Bool = false
    @Published public var showAmbientSheet: Bool = false
    @Published public var showModelLibrarySheet: Bool = false
    @Published public var showMemoryCenterSheet: Bool = false
    @Published public var pendingChatPrompt: String?

    public init() {}

    public func navigate(to destination: DeepLinkDestination) {
        switch destination {
        case .home:
            selectedTab = .home
        case .chat(let prompt):
            pendingChatPrompt = prompt
            selectedTab = .chat
        case .voice:
            showVoiceModal = true
        case .comfort:
            selectedTab = .comfort
        case .entertainment:
            selectedTab = .entertainment
        case .safety:
            showSafetySheet = true
        case .sessions:
            showSessionsSheet = true
        case .ambient:
            showAmbientSheet = true
        case .randomQuestion:
            pendingChatPrompt = "Ask me a random question!"
            selectedTab = .chat
        case .models:
            showModelLibrarySheet = true
        case .memory:
            showMemoryCenterSheet = true
        }
    }
}
