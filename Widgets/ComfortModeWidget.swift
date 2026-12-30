import WidgetKit
import SwiftUI

public struct ComfortModeWidget: Widget {
    public let kind = "ComfortModeWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HighBuddyTimelineProvider()) { _ in
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "leaf.fill")
                    .font(.title2)
                    .foregroundStyle(Color(red: 0.063, green: 0.725, blue: 0.506))
                Text("Comfort Mode")
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text("Guided breathing, grounding & calm ambience.")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.72))
                Spacer()
                Text("Tap to unwind")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color(red: 0.063, green: 0.725, blue: 0.506))
            }
            .widgetURL(URL(string: "highbuddy://comfort"))
            .containerBackground(for: .widget) {
                LinearGradient(
                    colors: [Color(red: 0.03, green: 0.07, blue: 0.07), Color(red: 0.05, green: 0.17, blue: 0.14)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .configurationDisplayName("Comfort Mode")
        .description("One-tap shortcut to guided breathing, grounding, and calm ambience.")
        .supportedFamilies([.systemSmall])
    }
}
