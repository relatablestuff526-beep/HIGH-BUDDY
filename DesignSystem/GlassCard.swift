import SwiftUI

public struct GlassCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    private let padding: CGFloat
    private let cornerRadius: CGFloat
    private let glowColor: Color?
    private let content: Content

    public init(
        padding: CGFloat = 16,
        cornerRadius: CGFloat = 22,
        glowColor: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.glowColor = glowColor
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(HBTheme.surface(for: colorScheme).opacity(colorScheme == .dark ? 0.86 : 0.94))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                glowColor?.opacity(0.32) ?? HBTheme.cardStroke(for: colorScheme),
                                lineWidth: 1
                            )
                    )
                    .shadow(
                        color: (glowColor ?? .black).opacity(colorScheme == .dark ? 0.24 : 0.08),
                        radius: 14,
                        x: 0,
                        y: 6
                    )
            )
    }
}
