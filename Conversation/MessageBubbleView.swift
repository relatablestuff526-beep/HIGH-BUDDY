import SwiftUI
import UIKit

public struct MessageBubbleView: View {
    @Environment(\.colorScheme) private var colorScheme
    public let message: ChatMessage
    public let palette: AccentPalette
    public let onRegenerate: (() -> Void)?
    public let onSpeak: (() -> Void)?

    @State private var copiedFeedback = false

    public init(
        message: ChatMessage,
        palette: AccentPalette,
        onRegenerate: (() -> Void)? = nil,
        onSpeak: (() -> Void)? = nil
    ) {
        self.message = message
        self.palette = palette
        self.onRegenerate = onRegenerate
        self.onSpeak = onSpeak
    }

    private var isUser: Bool { message.role == .user }

    public var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isUser { Spacer(minLength: 42) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if !isUser {
                    HStack(spacing: 6) {
                        Label(message.source.badgeLabel, systemImage: message.source.sfSymbol)
                            .font(HBTypography.badge)
                            .foregroundStyle(sourceTint)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(sourceTint.opacity(0.14)))

                        Text(DateFormatting.shortTime(message.timestamp))
                            .font(.caption2)
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    }
                }

                Text(message.content)
                    .font(HBTypography.body)
                    .foregroundStyle(isUser ? .white : HBTheme.primaryText(for: colorScheme))
                    .textSelection(.enabled)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(
                                isUser
                                ? AnyShapeStyle(HBTheme.accentGradient(for: palette))
                                : AnyShapeStyle(HBTheme.surface(for: colorScheme))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(
                                        message.source == .emergencySafety
                                        ? HBTheme.coral.opacity(0.75)
                                        : (isUser ? .clear : HBTheme.cardStroke(for: colorScheme)),
                                        lineWidth: message.source == .emergencySafety ? 1.5 : 1
                                    )
                            )
                    )

                if isUser {
                    Text(DateFormatting.shortTime(message.timestamp))
                        .font(.caption2)
                        .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                } else {
                    HStack(spacing: 12) {
                        Button {
                            UIPasteboard.general.string = message.content
                            HapticsManager.shared.selection()
                            copiedFeedback = true
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copiedFeedback = false }
                        } label: {
                            Label(copiedFeedback ? "Copied" : "Copy", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }

                        if let onSpeak {
                            Button(action: onSpeak) {
                                Label("Read Aloud", systemImage: "speaker.wave.2")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                            }
                        }

                        if let onRegenerate, message.source != .emergencySafety {
                            Button(action: onRegenerate) {
                                Label("Regenerate", systemImage: "arrow.clockwise")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                            }
                        }
                    }
                    .padding(.leading, 4)
                }
            }

            if !isUser { Spacer(minLength: 34) }
        }
        .accessibilityElement(children: .combine)
    }

    private var sourceTint: Color {
        switch message.source {
        case .localLLM: return HBTheme.emerald
        case .appleFoundationModels: return HBTheme.purple
        case .liteRT: return HBTheme.cyan
        case .onDeviceNLP: return HBTheme.cyan
        case .supportiveEngine: return HBTheme.emerald
        case .entertainmentEngine: return HBTheme.amber
        case .emergencySafety: return HBTheme.coral
        default: return HBTheme.violet
        }
    }
}
