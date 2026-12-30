import SwiftUI

public struct AmbientVisualCanvas: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public let theme: AmbientVisualTheme
    public let isPlaying: Bool

    public init(theme: AmbientVisualTheme, isPlaying: Bool) {
        self.theme = theme
        self.isPlaying = isPlaying
    }

    private var colors: [Color] {
        switch theme {
        case .auroraDrift: return [HBTheme.violet, HBTheme.cyan, HBTheme.emerald]
        case .deepOcean: return [Color(red: 0.04, green: 0.25, blue: 0.52), HBTheme.cyan, Color(red: 0.03, green: 0.12, blue: 0.28)]
        case .starlightCalm: return [Color(red: 0.22, green: 0.16, blue: 0.48), HBTheme.purple, Color(red: 0.06, green: 0.07, blue: 0.16)]
        case .forestMist: return [HBTheme.emerald, Color(red: 0.07, green: 0.34, blue: 0.28), HBTheme.cyan]
        }
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate * (isPlaying ? 0.55 : 0.2)
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(HBTheme.oledBlack))

                for i in 0..<3 {
                    let xRatio = 0.5 + 0.28 * cos(t * 0.7 + Double(i) * 2.1)
                    let yRatio = 0.5 + 0.25 * sin(t * 0.5 + Double(i) * 1.7)
                    let center = CGPoint(x: size.width * xRatio, y: size.height * yRatio)
                    let radius = min(size.width, size.height) * (0.58 + 0.08 * sin(t + Double(i)))

                    let gradient = Gradient(colors: [colors[i].opacity(0.42), .clear])
                    context.fill(
                        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)),
                        with: .radialGradient(gradient, center: center, startRadius: 6, endRadius: radius)
                    )
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
    }
}
