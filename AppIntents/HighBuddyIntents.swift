import Foundation
import AppIntents

@available(iOS 17.0, *)
public struct StartConversationIntent: AppIntent {
    public static var title: LocalizedStringResource = "Start a HIGH BUDDY Conversation"
    public static var description = IntentDescription("Opens HIGH BUDDY directly into a fresh text conversation.")
    public static var openAppWhenRun: Bool = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .highBuddyDeepLink, object: DeepLinkDestination.chat(prompt: nil))
        return .result()
    }
}

@available(iOS 17.0, *)
public struct OpenVoiceModeIntent: AppIntent {
    public static var title: LocalizedStringResource = "Open HIGH BUDDY Voice Mode"
    public static var description = IntentDescription("Launches HIGH BUDDY directly into Voice Companion mode.")
    public static var openAppWhenRun: Bool = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .highBuddyDeepLink, object: DeepLinkDestination.voice)
        return .result()
    }
}

@available(iOS 17.0, *)
public struct OpenComfortModeIntent: AppIntent {
    public static var title: LocalizedStringResource = "Open HIGH BUDDY Comfort Mode"
    public static var description = IntentDescription("Opens HIGH BUDDY's calm breathing, grounding, and relaxation space.")
    public static var openAppWhenRun: Bool = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .highBuddyDeepLink, object: DeepLinkDestination.comfort)
        return .result()
    }
}

@available(iOS 17.0, *)
public struct GenerateRandomQuestionIntent: AppIntent {
    public static var title: LocalizedStringResource = "Generate a Random Question"
    public static var description = IntentDescription("Returns a fun, imaginative, or philosophical question from HIGH BUDDY offline.")
    public static var openAppWhenRun: Bool = false

    public init() {}

    public func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let picked = EntertainmentContentEngine.randomQuestions.randomElement() ?? EntertainmentContentEngine.randomQuestions[0]
        return .result(value: picked.prompt, dialog: IntentDialog(stringLiteral: picked.prompt))
    }
}

@available(iOS 17.0, *)
public struct OpenEntertainmentCenterIntent: AppIntent {
    public static var title: LocalizedStringResource = "Open HIGH BUDDY Entertainment Center"
    public static var description = IntentDescription("Opens games, stories, weird facts, and random questions in HIGH BUDDY.")
    public static var openAppWhenRun: Bool = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .highBuddyDeepLink, object: DeepLinkDestination.entertainment)
        return .result()
    }
}
