import SwiftUI

public struct BiometricLockOverlay: View {
    @ObservedObject public var biometricAuth: BiometricAuthService
    public let palette: AccentPalette

    public init(biometricAuth: BiometricAuthService, palette: AccentPalette) {
        self.biometricAuth = biometricAuth
        self.palette = palette
    }

    public var body: some View {
        ZStack {
            AmbientGradientBackground(palette: palette, calmSubdued: true)

            VStack(spacing: 22) {
                CompanionAvatarView(mood: .sleeping, palette: palette, animationIntensity: .gentle, size: 120)

                Text("HIGH BUDDY Is Locked")
                    .font(HBTypography.sectionTitle)
                    .foregroundStyle(.white)

                Text("Authenticate with \(biometricAuth.availableBiometry.rawValue) to access your private conversations and notes.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.72))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                if let err = biometricAuth.lastError {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(HBTheme.amber)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                PrimaryActionButton("Unlock with \(biometricAuth.availableBiometry.rawValue)", systemImage: "faceid", palette: palette) {
                    Task { _ = await biometricAuth.unlock() }
                }
                .padding(.horizontal, 36)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            _ = await biometricAuth.unlock()
        }
    }
}
