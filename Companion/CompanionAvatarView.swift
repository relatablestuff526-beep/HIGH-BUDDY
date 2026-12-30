import SwiftUI

/// Expressive animated HIGH BUDDY companion character supporting all 8 moods and 4 visual styles.
public struct CompanionAvatarView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public let mood: CompanionMood
    public let style: CompanionAppearanceStyle
    public let palette: AccentPalette
    public let animationIntensity: AnimationIntensity
    public let audioLevel: CGFloat
    public let size: CGFloat

    @State private var floatOffset: CGFloat = 0
    @State private var auraScale: CGFloat = 1.0
    @State private var ringRotation: Double = 0
    @State private var blinkScaleY: CGFloat = 1.0
    @State private var blinkTask: Task<Void, Never>?

    public init(
        mood: CompanionMood,
        style: CompanionAppearanceStyle = .orb,
        palette: AccentPalette = .auroraViolet,
        animationIntensity: AnimationIntensity = .full,
        audioLevel: CGFloat = 0,
        size: CGFloat = 148
    ) {
        self.mood = mood
        self.style = style
        self.palette = palette
        self.animationIntensity = animationIntensity
        self.audioLevel = audioLevel
        self.size = size
    }

    private var primaryColor: Color {
        switch mood {
        case .supportive: return HBTheme.emerald
        case .listening: return HBTheme.cyan
        case .talking: return HBTheme.violet
        case .sleeping: return Color(red: 0.36, green: 0.38, blue: 0.65)
        case .curious: return HBTheme.cyan
        default: return HBTheme.primaryAccent(for: palette)
        }
    }

    private var secondaryColor: Color {
        switch mood {
        case .supportive: return HBTheme.cyan
        case .listening: return HBTheme.emerald
        case .sleeping: return HBTheme.violet.opacity(0.6)
        default: return HBTheme.secondaryAccent(for: palette)
        }
    }

    public var body: some View {
        let motion = reduceMotion ? 0.0 : animationIntensity.scaleFactor
        let reactiveBoost = 1.0 + (audioLevel * 0.14 * CGFloat(max(motion, 0.2)))

        ZStack {
            // Soft radial ambient glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [primaryColor.opacity(0.42), secondaryColor.opacity(0.14), .clear],
                        center: .center,
                        startRadius: size * 0.1,
                        endRadius: size * 0.72
                    )
                )
                .frame(width: size * 1.48, height: size * 1.48)
                .scaleEffect(auraScale * reactiveBoost)

            // Orbital waveform rings
            Ellipse()
                .stroke(
                    LinearGradient(colors: [primaryColor.opacity(0.65), secondaryColor.opacity(0.25)], startPoint: .leading, endPoint: .trailing),
                    lineWidth: max(1.5, size * 0.018)
                )
                .frame(width: size * 1.24, height: size * 0.66)
                .rotationEffect(.degrees(ringRotation))
                .opacity(mood == .sleeping ? 0.3 : 0.85)

            Ellipse()
                .stroke(
                    LinearGradient(colors: [secondaryColor.opacity(0.6), primaryColor.opacity(0.2)], startPoint: .top, endPoint: .bottom),
                    lineWidth: max(1.2, size * 0.014)
                )
                .frame(width: size * 1.18, height: size * 0.62)
                .rotationEffect(.degrees(-ringRotation * 0.75 + 48))
                .opacity(mood == .sleeping ? 0.2 : 0.7)

            // Main companion body shape
            companionBodyShape
                .frame(width: size, height: size)
                .shadow(color: primaryColor.opacity(0.45), radius: size * 0.16, x: 0, y: size * 0.06)
                .scaleEffect(reactiveBoost)

            // Face visor
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.04, green: 0.05, blue: 0.09), Color(red: 0.10, green: 0.11, blue: 0.17)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1.2)
                )
                .frame(width: size * 0.64, height: size * 0.46)
                .scaleEffect(reactiveBoost)

            // Expressive face (eyes + mouth + floating indicator)
            faceExpression
                .frame(width: size * 0.56, height: size * 0.38)
                .scaleEffect(reactiveBoost)

            // Sleeping Zzz or Thinking dots accent
            if mood == .sleeping {
                Image(systemName: "zzz")
                    .font(.system(size: size * 0.16, weight: .bold, design: .rounded))
                    .foregroundStyle(secondaryColor)
                    .offset(x: size * 0.42, y: -size * 0.38 + floatOffset * 0.4)
            } else if mood == .thinking {
                HStack(spacing: size * 0.03) {
                    ForEach(0..<3, id: \.self) { idx in
                        Circle()
                            .fill(secondaryColor)
                            .frame(width: size * 0.055, height: size * 0.055)
                            .opacity(auraScale > 1.03 ? (idx % 2 == 0 ? 1 : 0.45) : (idx % 2 == 0 ? 0.45 : 1))
                    }
                }
                .offset(x: size * 0.42, y: -size * 0.38)
            }
        }
        .offset(y: floatOffset * CGFloat(motion))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Companion character looking \(mood.displayName)")
        .onAppear {
            startAnimations()
            startBlinking()
        }
        .onChange(of: mood) { _, _ in
            startAnimations()
        }
        .onDisappear {
            blinkTask?.cancel()
        }
    }

    @ViewBuilder
    private var companionBodyShape: some View {
        let gradient = LinearGradient(
            colors: [
                Color.white.opacity(0.95),
                Color(red: 0.84, green: 0.87, blue: 0.96),
                primaryColor.opacity(0.35)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        switch style {
        case .orb:
            Circle()
                .fill(gradient)
                .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 1.5))
        case .nebula:
            Circle()
                .fill(
                    RadialGradient(
                        colors: [primaryColor.opacity(0.9), secondaryColor.opacity(0.65), HBTheme.graphite],
                        center: .topLeading,
                        startRadius: 4,
                        endRadius: size * 0.7
                    )
                )
                .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1.5))
        case .prism:
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                .fill(gradient)
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                        .strokeBorder(primaryColor.opacity(0.65), lineWidth: 2)
                )
        case .cloud:
            RoundedRectangle(cornerRadius: size * 0.42, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.92), secondaryColor.opacity(0.28)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: size * 0.42, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.4), lineWidth: 1.5)
                )
        }
    }

    @ViewBuilder
    private var faceExpression: some View {
        let eyeGlow = mood == .supportive ? HBTheme.emerald : HBTheme.cyan
        VStack(spacing: size * 0.045) {
            // Eyes
            HStack(spacing: size * 0.14) {
                eyeView(isLeft: true, color: eyeGlow)
                eyeView(isLeft: false, color: eyeGlow)
            }

            // Mouth
            mouthView(color: eyeGlow)
        }
    }

    @ViewBuilder
    private func eyeView(isLeft: Bool, color: Color) -> some View {
        switch mood {
        case .sleeping:
            Capsule()
                .fill(color.opacity(0.7))
                .frame(width: size * 0.12, height: size * 0.028)
        case .relaxed:
            Capsule()
                .fill(color)
                .frame(width: size * 0.11, height: size * 0.05)
                .shadow(color: color.opacity(0.7), radius: 5)
                .scaleEffect(y: blinkScaleY)
        case .curious:
            Circle()
                .fill(color)
                .frame(width: isLeft ? size * 0.12 : size * 0.095, height: isLeft ? size * 0.12 : size * 0.095)
                .shadow(color: color.opacity(0.8), radius: 6)
                .scaleEffect(y: blinkScaleY)
        case .supportive:
            RoundedRectangle(cornerRadius: size * 0.05)
                .fill(color)
                .frame(width: size * 0.10, height: size * 0.11)
                .shadow(color: color.opacity(0.8), radius: 6)
                .scaleEffect(y: blinkScaleY)
        default:
            Capsule()
                .fill(color)
                .frame(width: size * 0.095, height: size * 0.125)
                .shadow(color: color.opacity(0.85), radius: 6)
                .scaleEffect(y: blinkScaleY)
        }
    }

    @ViewBuilder
    private func mouthView(color: Color) -> some View {
        switch mood {
        case .happy, .relaxed, .supportive:
            SmileArc()
                .stroke(color, style: StrokeStyle(lineWidth: max(2.2, size * 0.028), lineCap: .round))
                .frame(width: size * 0.18, height: size * 0.07)
                .shadow(color: color.opacity(0.7), radius: 4)
        case .curious, .thinking:
            Capsule()
                .fill(color.opacity(0.85))
                .frame(width: size * 0.09, height: size * 0.032)
        case .listening:
            Circle()
                .stroke(color, lineWidth: max(2, size * 0.022))
                .frame(width: size * 0.08 + audioLevel * size * 0.05, height: size * 0.08 + audioLevel * size * 0.05)
        case .talking:
            Capsule()
                .fill(color)
                .frame(width: size * 0.16, height: size * 0.045 + audioLevel * size * 0.08)
                .shadow(color: color.opacity(0.8), radius: 5)
        case .sleeping:
            Capsule()
                .fill(color.opacity(0.5))
                .frame(width: size * 0.08, height: size * 0.02)
        }
    }

    private func startAnimations() {
        guard !reduceMotion && animationIntensity != .minimal else {
            floatOffset = 0
            auraScale = 1.0
            ringRotation = 0
            return
        }
        let speed: Double = {
            switch mood {
            case .sleeping, .relaxed, .supportive: return 3.6
            case .listening, .talking: return 1.5
            default: return 2.4
            }
        }()

        withAnimation(.easeInOut(duration: speed).repeatForever(autoreverses: true)) {
            floatOffset = mood == .sleeping ? -3 : -8
            auraScale = mood == .listening || mood == .talking ? 1.10 : 1.05
        }
        withAnimation(.linear(duration: mood == .sleeping ? 26 : 14).repeatForever(autoreverses: false)) {
            ringRotation = 360
        }
    }

    private func startBlinking() {
        blinkTask?.cancel()
        blinkTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64.random(in: 2_800_000_000...5_400_000_000))
                guard !Task.isCancelled else { break }
                if mood != .sleeping {
                    await MainActor.run {
                        withAnimation(.easeInOut(duration: 0.09)) { blinkScaleY = 0.1 }
                    }
                    try? await Task.sleep(nanoseconds: 110_000_000)
                    await MainActor.run {
                        withAnimation(.easeInOut(duration: 0.12)) { blinkScaleY = 1.0 }
                    }
                }
            }
        }
    }
}

private struct SmileArc: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.2))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.2),
            control: CGPoint(x: rect.midX, y: rect.maxY + rect.height * 0.35)
        )
        return path
    }
}
