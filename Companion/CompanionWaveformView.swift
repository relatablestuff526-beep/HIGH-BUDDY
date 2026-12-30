import SwiftUI

/// Modern responsive audio waveform visualizer driven by live microphone/speech energy.
public struct CompanionWaveformView: View {
    public let level: CGFloat
    public let isActive: Bool
    public let barCount: Int
    public let primaryColor: Color
    public let secondaryColor: Color

    @State private var phase: Double = 0

    public init(
        level: CGFloat,
        isActive: Bool,
        barCount: Int = 24,
        primaryColor: Color = HBTheme.violet,
        secondaryColor: Color = HBTheme.cyan
    ) {
        self.level = level
        self.isActive = isActive
        self.barCount = barCount
        self.primaryColor = primaryColor
        self.secondaryColor = secondaryColor
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isActive)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 4) {
                ForEach(0..<barCount, id: \.self) { index in
                    let normalizedIndex = Double(index) / Double(max(1, barCount - 1))
                    let centerWeight = 1.0 - abs(normalizedIndex - 0.5) * 1.65
                    let wave = (sin(t * 6.0 + Double(index) * 0.65) + 1.0) * 0.5
                    let energy = isActive ? max(0.18, Double(level)) : 0.08
                    let height = max(6, CGFloat(centerWeight * (0.28 + wave * 0.72) * energy * 68))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [primaryColor, secondaryColor],
                                startPoint: .bottom,
                                endPoint: .top
                            )
                        )
                        .frame(width: 4, height: height)
                        .animation(.easeOut(duration: 0.08), value: level)
                }
            }
            .frame(height: 74)
        }
        .accessibilityHidden(true)
    }
}
