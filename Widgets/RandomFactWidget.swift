import WidgetKit
import SwiftUI

public struct RandomFactWidget: Widget {
    public let kind = "RandomFactWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HighBuddyTimelineProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                Label("Weird Fact", systemImage: "sparkles")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.659, green: 0.333, blue: 0.969))
                Text(entry.featuredFact)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(4)
                Spacer()
                Text("HIGH BUDDY Offline Facts")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.55))
            }
            .widgetURL(URL(string: "highbuddy://entertainment"))
            .containerBackground(for: .widget) {
                LinearGradient(
                    colors: [Color(red: 0.05, green: 0.05, blue: 0.11), Color(red: 0.15, green: 0.08, blue: 0.25)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .configurationDisplayName("Weird Fact")
        .description("Discover mind-bending science, space, and nature facts right on your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
