import Foundation
import AppIntents

@available(iOS 17.0, *)
public struct HighBuddyShortcuts: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartConversationIntent(),
            phrases: [
                "Chat with \(.applicationName)",
                "Start a conversation in \(.applicationName)"
            ],
            shortTitle: "Start Chat",
            systemImageName: "bubble.left.and.bubble.right.fill"
        )
        AppShortcut(
            intent: OpenVoiceModeIntent(),
            phrases: [
                "Talk to \(.applicationName)",
                "Open voice mode in \(.applicationName)"
            ],
            shortTitle: "Voice Mode",
            systemImageName: "waveform.circle.fill"
        )
        AppShortcut(
            intent: OpenComfortModeIntent(),
            phrases: [
                "Open comfort mode in \(.applicationName)",
                "Help me relax with \(.applicationName)"
            ],
            shortTitle: "Comfort Mode",
            systemImageName: "leaf.fill"
        )
        AppShortcut(
            intent: GenerateRandomQuestionIntent(),
            phrases: [
                "Ask a random question with \(.applicationName)"
            ],
            shortTitle: "Random Question",
            systemImageName: "sparkles"
        )
        AppShortcut(
            intent: OpenEntertainmentCenterIntent(),
            phrases: [
                "Open entertainment in \(.applicationName)"
            ],
            shortTitle: "Entertainment",
            systemImageName: "gamecontroller.fill"
        )
    }
}
