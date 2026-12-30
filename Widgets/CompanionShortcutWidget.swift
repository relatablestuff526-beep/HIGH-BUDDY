import WidgetKit
import SwiftUI

public struct CompanionShortcutWidget: Widget {
    public let kind = "CompanionShortcutWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HighBuddyTimelineProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "sparkles")
                        .foregroundStyle(Color(red: 0.545, green: 0.361, blue: 0.965))
                    Text("HIGH BUDDY")
                        .font(.caption2.weight(.black))
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                }
                Text(entry.companionName)
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                Text(entry.personalityName)
                    .font(.caption2)
                    .foregroundStyle(Color(red: 0.024, green: 0.714, blue: 0.831))
                Spacer()
                HStack(spacing: 8) {
                    Link(destination: URL(string: "highbuddy://chat")!) {
                        Label("Chat", systemImage: "bubble.left.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color(red: 0.545, green: 0.361, blue: 0.965)))
                    }
                    Link(destination: URL(string: "highbuddy://voice")!) {
                        Label("Voice", systemImage: "mic.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color(red: 0.063, green: 0.725, blue: 0.506)))
                    }
                }
            }
            .widgetURL(URL(string: "highbuddy://chat"))
            .containerBackground(for: .widget) {
                LinearGradient(
                    colors: [Color(red: 0.04, green: 0.04, blue: 0.08), Color(red: 0.11, green: 0.09, blue: 0.22)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .configurationDisplayName("Companion Shortcut")
        .description("Jump straight into Text Chat or Voice Mode with HIGH BUDDY.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
