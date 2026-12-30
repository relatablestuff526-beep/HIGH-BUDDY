import SwiftUI

public struct HBEmptyStateView: View {
    @Environment(\.colorScheme) private var colorScheme
    private let icon: String
    private let title: String
    private let message: String
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        icon: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 36, weight: .medium))
                .foregroundStyle(HBTheme.violet)
                .padding(16)
                .background(Circle().fill(HBTheme.violet.opacity(0.14)))

            Text(title)
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                .multilineTextAlignment(.center)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(HBTheme.violet))
                    .padding(.top, 4)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
    }
}

public struct HBLoadingView: View {
    @Environment(\.colorScheme) private var colorScheme
    private let message: String

    public init(_ message: String = "Loading...") {
        self.message = message
    }

    public var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .controlSize(.large)
                .tint(HBTheme.cyan)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }
}

public struct HBErrorBanner: View {
    private let message: String
    private let retryTitle: String?
    private let onRetry: (() -> Void)?

    public init(message: String, retryTitle: String? = "Retry", onRetry: (() -> Void)? = nil) {
        self.message = message
        self.retryTitle = retryTitle
        self.onRetry = onRetry
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(HBTheme.amber)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let retryTitle, let onRetry {
                Button(retryTitle, action: onRetry)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(HBTheme.cyan)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(HBTheme.amber.opacity(0.16))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(HBTheme.amber.opacity(0.35), lineWidth: 1)
                )
        )
    }
}
