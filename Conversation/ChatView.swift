import SwiftUI

public struct ChatView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL

    @ObservedObject public var viewModel: ConversationViewModel
    @ObservedObject public var speechService: SpeechSynthesisService
    public let activeModelLabel: String
    public let onOpenVoice: () -> Void
    public let onOpenModelLibrary: () -> Void
    public let onOpenSafety: () -> Void

    @State private var showConversationsSheet = false
    @State private var showPersonalitySheet = false
    @State private var showVisionScanner = false
    @FocusState private var isComposerFocused: Bool

    public init(
        viewModel: ConversationViewModel,
        speechService: SpeechSynthesisService,
        activeModelLabel: String,
        onOpenVoice: @escaping () -> Void,
        onOpenModelLibrary: @escaping () -> Void,
        onOpenSafety: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.speechService = speechService
        self.activeModelLabel = activeModelLabel
        self.onOpenVoice = onOpenVoice
        self.onOpenModelLibrary = onOpenModelLibrary
        self.onOpenSafety = onOpenSafety
    }

    private var palette: AccentPalette { viewModel.store.settings.accentPalette }

    public var body: some View {
        ZStack {
            AmbientGradientBackground(
                palette: palette,
                intensity: viewModel.store.settings.animationIntensity
            )

            VStack(spacing: 0) {
                headerBar

                if let emergency = viewModel.activeEmergencyBanner, emergency.level != .none {
                    emergencyQuickCard(emergency)
                        .padding(.horizontal)
                        .padding(.top, 8)
                }

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 14) {
                            if let thread = viewModel.activeConversation, !thread.messages.isEmpty {
                                ForEach(thread.messages) { message in
                                    MessageBubbleView(
                                        message: message,
                                        palette: palette,
                                        onRegenerate: {
                                            Task { await viewModel.regenerateMessage(message) }
                                        },
                                        onSpeak: {
                                            speechService.speak(
                                                message.content,
                                                voiceIdentifier: viewModel.store.settings.selectedVoiceIdentifier,
                                                rate: viewModel.store.settings.voiceSpeakingRate
                                            )
                                        }
                                    )
                                    .id(message.id)
                                }
                            } else {
                                emptyChatWelcome
                            }

                            if viewModel.isGenerating {
                                typingOrStreamingBubble
                                    .id("streaming-indicator")
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, 14)
                    }
                    .onChange(of: viewModel.activeConversation?.messages.count) { _, _ in
                        if let lastID = viewModel.activeConversation?.messages.last?.id {
                            withAnimation(.easeOut(duration: 0.25)) {
                                proxy.scrollTo(lastID, anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: viewModel.streamingText) { _, _ in
                        withAnimation(.easeOut(duration: 0.15)) {
                            proxy.scrollTo("streaming-indicator", anchor: .bottom)
                        }
                    }
                }

                composerBar
            }
        }
        .sheet(isPresented: $showConversationsSheet) {
            ConversationListView(viewModel: viewModel)
        }
        .sheet(isPresented: $showPersonalitySheet) {
            PersonalityPickerView(store: viewModel.store) { selected in
                if let threadID = viewModel.activeConversation?.id {
                    viewModel.store.updateConversationPersonality(conversationID: threadID, personalityID: selected.id)
                }
            }
        }
        .sheet(isPresented: $showVisionScanner) {
            VisionTextScannerView { scannedPrompt in
                Task { await viewModel.sendMessage(scannedPrompt, customUserSource: .visionOnDevice) }
            }
        }
    }

    private var headerBar: some View {
        HStack(spacing: 10) {
            Button {
                showConversationsSheet = true
            } label: {
                Image(systemName: "line.3.horizontal.decrease.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(HBTheme.primaryAccent(for: palette))
            }
            .accessibilityLabel("Conversation history")

            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.activeConversation?.title ?? viewModel.store.settings.companionName)
                    .font(HBTypography.cardTitle)
                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                    .lineLimit(1)

                HStack(spacing: 8) {
                    Button {
                        showPersonalitySheet = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.activePersonality.sfSymbol)
                                .font(.caption2)
                            Text(viewModel.activePersonality.name)
                                .font(.caption2.weight(.semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .foregroundStyle(HBTheme.cyan)
                    }

                    Button(action: onOpenModelLibrary) {
                        Label(activeModelLabel, systemImage: "cpu.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(HBTheme.emerald)
                            .lineLimit(1)
                    }
                }
            }

            Spacer()

            Button {
                viewModel.startNewConversation()
                HapticsManager.shared.tap()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                    .padding(8)
                    .background(Circle().fill(HBTheme.surface(for: colorScheme)))
            }
            .accessibilityLabel("New conversation")

            Button(action: onOpenVoice) {
                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(HBTheme.violet)
            }
            .accessibilityLabel("Open Voice Mode")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial.opacity(colorScheme == .dark ? 0.55 : 0.85))
    }

    private func emergencyQuickCard(_ result: EmergencySafetyResult) -> some View {
        GlassCard(padding: 12, cornerRadius: 16, glowColor: HBTheme.coral) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(result.guidanceTitle ?? "Emergency Support", systemImage: "cross.case.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.coral)
                    Spacer()
                    Button {
                        viewModel.activeEmergencyBanner = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    if result.showEmergency911 {
                        Button {
                            if let url = URL(string: "tel://911") { openURL(url) }
                        } label: {
                            Label("Call 911", systemImage: "phone.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(HBTheme.coral))
                        }
                    }

                    if result.showCrisis988 {
                        Button {
                            if let url = URL(string: "tel://988") { openURL(url) }
                        } label: {
                            Label("Call 988", systemImage: "heart.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(HBTheme.violet))
                        }
                    }

                    if result.showTrustedContact {
                        Button {
                            if let url = viewModel.store.settings.trustedContact.telURL {
                                openURL(url)
                            } else {
                                onOpenSafety()
                            }
                        } label: {
                            Label(
                                viewModel.store.settings.trustedContact.isConfigured
                                    ? "Call \(viewModel.store.settings.trustedContact.name)"
                                    : "Trusted Contact",
                                systemImage: "person.crop.circle.badge.checkmark"
                            )
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(HBTheme.cyan))
                        }
                    }
                }
            }
        }
    }

    private var emptyChatWelcome: some View {
        VStack(spacing: 18) {
            CompanionAvatarView(
                mood: viewModel.companionState.currentMood,
                style: viewModel.store.settings.companionAppearance,
                palette: palette,
                animationIntensity: viewModel.store.settings.animationIntensity,
                size: 112
            )
            .padding(.top, 16)

            VStack(spacing: 6) {
                Text("Chat with \(viewModel.store.settings.companionName)")
                    .font(HBTypography.sectionTitle)
                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                Text("\(viewModel.activePersonality.name) • \(activeModelLabel)")
                    .font(.footnote)
                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    .multilineTextAlignment(.center)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Try starting with:")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    .padding(.leading, 4)

                ForEach(EntertainmentContentEngine.conversationStarters.prefix(4), id: \.self) { starter in
                    Button {
                        Task { await viewModel.sendMessage(starter) }
                    } label: {
                        HStack {
                            Text(starter)
                                .font(.subheadline)
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "arrow.up.right.circle.fill")
                                .foregroundStyle(HBTheme.cyan)
                        }
                        .padding(13)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(HBTheme.surface(for: colorScheme))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(HBTheme.cardStroke(for: colorScheme), lineWidth: 1)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 12)
    }

    private var typingOrStreamingBubble: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Label(
                    viewModel.streamingText.isEmpty ? "Generating locally..." : viewModel.streamingSource.badgeLabel,
                    systemImage: viewModel.streamingSource.sfSymbol
                )
                .font(HBTypography.badge)
                .foregroundStyle(HBTheme.emerald)

                if viewModel.streamingText.isEmpty {
                    HStack(spacing: 6) {
                        ProgressView().scaleEffect(0.8).tint(HBTheme.cyan)
                        Text("\(viewModel.store.settings.companionName) is thinking...")
                            .font(.footnote)
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    }
                } else {
                    Text(viewModel.streamingText)
                        .font(HBTypography.body)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(HBTheme.surface(for: colorScheme))
            )
            Spacer(minLength: 40)
        }
    }

    private var composerBar: some View {
        HStack(alignment: .bottom, spacing: 10) {
            Button {
                showVisionScanner = true
            } label: {
                Image(systemName: "viewfinder.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(HBTheme.cyan)
            }
            .accessibilityLabel("Scan text or photo with Vision")

            TextField("Say anything to \(viewModel.store.settings.companionName)...", text: $viewModel.draftText, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .focused($isComposerFocused)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(HBTheme.surface(for: colorScheme))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(HBTheme.cardStroke(for: colorScheme), lineWidth: 1)
                        )
                )
                .onSubmit {
                    Task { await viewModel.sendDraft() }
                }

            if viewModel.isGenerating {
                Button {
                    viewModel.cancelGeneration()
                    HapticsManager.shared.tap()
                } label: {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(HBTheme.coral)
                }
                .accessibilityLabel("Stop generating")
            } else {
                Button {
                    isComposerFocused = false
                    Task { await viewModel.sendDraft() }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(
                            viewModel.draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? HBTheme.secondaryText(for: colorScheme)
                            : HBTheme.primaryAccent(for: palette)
                        )
                }
                .disabled(viewModel.draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Send message")
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial.opacity(colorScheme == .dark ? 0.65 : 0.9))
    }
}
