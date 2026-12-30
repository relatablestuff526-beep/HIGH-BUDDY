import SwiftUI

public struct AmbientGradientBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let palette: AccentPalette
    private let intensity: AnimationIntensity
    private let calmSubdued: Bool

    @State private var animateDrift = false

    public init(
        palette: AccentPalette = .auroraViolet,
        intensity: AnimationIntensity = .full,
        calmSubdued: Bool = false
    ) {
        self.palette = palette
        self.intensity = intensity
        self.calmSubdued = calmSubdued
    }

    public var body: some View {
        ZStack {
            HBTheme.background(for: colorScheme)
                .ignoresSafeArea()

            if !calmSubdued || colorScheme == .dark {
                let primary = HBTheme.primaryAccent(for: palette)
                let secondary = HBTheme.secondaryAccent(for: palette)
                let opacityFactor = calmSubdued ? 0.11 : (colorScheme == .dark ? 0.22 : 0.12)
                let offsetAmount: CGFloat = (reduceMotion || intensity == .minimal) ? 0 : (animateDrift ? 28 : -28)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [primary.opacity(opacityFactor), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 240
                        )
                    )
                    .frame(width: 420, height: 420)
                    .offset(x: -110 + offsetAmount, y: -230)
                    .blur(radius: 30)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [secondary.opacity(opacityFactor * 0.85), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 220
                        )
                    )
                    .frame(width: 380, height: 380)
                    .offset(x: 130 - offsetAmount, y: 240)
                    .blur(radius: 34)
            }
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion && intensity != .minimal else { return }
            withAnimation(.easeInOut(duration: calmSubdued ? 10 : 7).repeatForever(autoreverses: true)) {
                animateDrift = true
            }
        }
    }
}
