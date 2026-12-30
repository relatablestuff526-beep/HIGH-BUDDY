import WidgetKit
import SwiftUI

public struct DailyQuestionWidget: Widget {
    public let kind = "DailyQuestionWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HighBuddyTimelineProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                Label("Daily Question", systemImage: "questionmark.bubble.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.024, green: 0.714, blue: 0.831))
                Text(entry.dailyQuestion)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(4)
                Spacer()
                Text("Tap to discuss with \(entry.companionName)")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .widgetURL(URL(string: "highbuddy://question"))
            .containerBackground(for: .widget) {
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.06, blue: 0.12), Color(red: 0.08, green: 0.16, blue: 0.24)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .configurationDisplayName("Daily Question")
        .description("A fresh imaginative or philosophical question to spark curiosity.")
        .supportedFamilies([.systemMedium])
    }
}
