import WidgetKit
import SwiftUI

public struct HighBuddyWidgetEntry: TimelineEntry {
    public let date: Date
    public let companionName: String
    public let personalityName: String
    public let dailyQuestion: String
    public let featuredFact: String
}

public struct HighBuddyTimelineProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> HighBuddyWidgetEntry {
        HighBuddyWidgetEntry(
            date: Date(),
            companionName: "Buddy",
            personalityName: "The Buddy",
            dailyQuestion: "If clouds had flavors based on their shape, what would a thunderstorm taste like?",
            featuredFact: "Octopuses have three hearts and blue copper-based blood."
        )
    }

    public func getSnapshot(in context: Context, completion: @escaping (HighBuddyWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<HighBuddyWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 3, to: Date()) ?? Date().addingTimeInterval(10800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry() -> HighBuddyWidgetEntry {
        HighBuddyWidgetEntry(
            date: Date(),
            companionName: SharedAppGroup.readCompanionName(),
            personalityName: SharedAppGroup.readPersonalityName(),
            dailyQuestion: SharedAppGroup.readDailyQuestion(),
            featuredFact: SharedAppGroup.readFeaturedFact()
        )
    }
}
