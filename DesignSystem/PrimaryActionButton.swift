import SwiftUI

public struct PrimaryActionButton: View {
    private let title: String
    private let systemImage: String?
    private let palette: AccentPalette
    private let isLoading: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        palette: AccentPalette = .auroraViolet,
        isLoading: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.palette = palette
        self.isLoading = isLoading
        self.action = action
    }

    public var body: some View {
        Button {
            HapticsManager.shared.tap()
            action()
        } label: {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .padding(.horizontal, 18)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(HBTheme.accentGradient(for: palette))
                    .shadow(color: HBTheme.primaryAccent(for: palette).opacity(0.35), radius: 12, x: 0, y: 6)
            )
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }
}
