import SwiftUI

public struct VoiceCompanionView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject public var viewModel: VoiceCompanionViewModel
    @ObservedObject public var recognition: SpeechRecognitionService
    @ObservedObject public var synthesis: SpeechSynthesisService
    public let activeModelLabel: String
    public let onReturnToText: () -> Void

    @State private var showVoiceSettings = false

    public init(
        viewModel: VoiceCompanionViewModel,
        activeModelLabel: String = "Local LLM",
        onReturnToText: @escaping () -> Void
    ) {
        self.viewModel = viewModel
        self.recognition = viewModel.recognitionService
        self.synthesis = viewModel.synthesisService
        self.activeModelLabel = activeModelLabel
        self.onReturnToText = onReturnToText
    }

    private var settings: AppSettings {
        viewModel.conversationViewModel.store.settings
    }

    public var body: some View {
        ZStack {
            AmbientGradientBackground(
                palette: settings.accentPalette,
                intensity: settings.animationIntensity
            )

            VStack(spacing: 20) {
                // Top Bar
                HStack {
                    Button {
                        viewModel.stopAll()
                        onReturnToText()
                        dismiss()
                    } label: {
                        Label("Text Chat", systemImage: "bubble.left.and.bubble.right.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                    }

                    Spacer()

                    Button {
                        showVoiceSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(Circle().fill(Color.white.opacity(0.12)))
                    }
                    .accessibilityLabel("Voice Settings")
                }
                .padding(.horizontal)
                .padding(.top, 8)

                // State + Active Model badge
                VStack(spacing: 6) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(statusColor)
                            .frame(width: 9, height: 9)
                        Text(viewModel.state.rawValue)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text("•")
                            .foregroundStyle(.white.opacity(0.4))
                        Text(viewModel.conversationViewModel.activePersonality.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(HBTheme.cyan)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Color.white.opacity(0.08)))

                    Label(activeModelLabel, systemImage: "cpu.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(HBTheme.emerald.opacity(0.9))
                }

                Spacer(minLength: 4)

                // Animated Companion Character
                CompanionAvatarView(
                    mood: viewModel.companionMood,
                    style: settings.companionAppearance,
                    palette: settings.accentPalette,
                    animationIntensity: settings.animationIntensity,
                    audioLevel: viewModel.activeAudioLevel,
                    size: 174
                )

                // Live Waveform
                CompanionWaveformView(
                    level: viewModel.activeAudioLevel,
                    isActive: recognition.isListening || synthesis.isSpeaking,
                    primaryColor: recognition.isListening ? HBTheme.cyan : HBTheme.violet,
                    secondaryColor: HBTheme.emerald
                )
                .padding(.horizontal, 28)

                // Live Transcript & Response Card
                GlassCard(padding: 16, cornerRadius: 22) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let error = viewModel.errorBanner {
                            HBErrorBanner(message: error, retryTitle: "Retry") {
                                Task { await viewModel.startListening() }
                            }
                        }

                        if recognition.isListening {
                            Text("You're saying:")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HBTheme.cyan)
                            Text(recognition.liveTranscript.isEmpty ? "Listening... speak naturally." : recognition.liveTranscript)
                                .font(.body)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        } else if !viewModel.lastBuddyReply.isEmpty {
                            HStack {
                                Label(viewModel.lastReplySource.badgeLabel, systemImage: viewModel.lastReplySource.sfSymbol)
                                    .font(HBTypography.badge)
                                    .foregroundStyle(HBTheme.emerald)
                                Spacer()
                                if !viewModel.lastUserTranscript.isEmpty {
                                    Text("\"\(viewModel.lastUserTranscript)\"")
                                        .font(.caption2)
                                        .foregroundStyle(.white.opacity(0.55))
                                        .lineLimit(1)
                                }
                            }
                            ScrollView {
                                Text(viewModel.lastBuddyReply)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.92))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .frame(maxHeight: 110)
                        } else {
                            Text("Tap the microphone to talk, or hold for push-to-talk. Audio is processed live and never recorded or saved.")
                                .font(.footnote)
                                .foregroundStyle(.white.opacity(0.7))
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(.horizontal)

                // Hands-Free Mode Toggle
                Toggle(isOn: $viewModel.isHandsFreeMode) {
                    Label("Hands-Free Conversation (Foreground Only)", systemImage: "waveform.and.mic")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.85))
                }
                .tint(HBTheme.emerald)
                .padding(.horizontal, 24)
                .onChange(of: viewModel.isHandsFreeMode) { _, newValue in
                    viewModel.conversationViewModel.store.settings.handsFreeVoiceEnabled = newValue
                }

                // Primary Controls: Mute / Mic / Stop
                HStack(spacing: 26) {
                    Button {
                        viewModel.toggleMute()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: synthesis.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(synthesis.isMuted ? HBTheme.amber : .white)
                                .frame(width: 56, height: 56)
                                .background(Circle().fill(Color.white.opacity(0.12)))
                            Text(synthesis.isMuted ? "Muted" : "Audio On")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                    .accessibilityLabel(synthesis.isMuted ? "Unmute speech" : "Mute speech")

                    Button {
                        Task { await viewModel.toggleMicrophone() }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    recognition.isListening
                                    ? LinearGradient(colors: [HBTheme.cyan, HBTheme.emerald], startPoint: .topLeading, endPoint: .bottomTrailing)
                                    : HBTheme.accentGradient(for: settings.accentPalette)
                                )
                                .frame(width: 82, height: 82)
                                .shadow(color: (recognition.isListening ? HBTheme.cyan : HBTheme.violet).opacity(0.55), radius: 18)

                            Image(systemName: recognition.isListening ? "waveform" : "mic.fill")
                                .font(.system(size: 32, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .accessibilityLabel(recognition.isListening ? "Stop listening and send" : "Start listening")

                    Button {
                        viewModel.stopAll()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(HBTheme.coral)
                                .frame(width: 56, height: 56)
                                .background(Circle().fill(HBTheme.coral.opacity(0.18)))
                            Text("Stop")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                    .accessibilityLabel("Stop voice activity")
                }
                .padding(.bottom, 18)
            }
        }
        .preferredColorScheme(.dark)
        .onDisappear {
            viewModel.stopAll()
        }
        .sheet(isPresented: $showVoiceSettings) {
            VoicePreferencesSheet(store: viewModel.conversationViewModel.store, synthesis: synthesis)
        }
    }

    private var statusColor: Color {
        switch viewModel.state {
        case .idle: return HBTheme.emerald
        case .listening: return HBTheme.cyan
        case .processing: return HBTheme.amber
        case .speaking: return HBTheme.violet
        case .error: return HBTheme.coral
        }
    }
}

private struct VoicePreferencesSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: PersistenceStore
    @ObservedObject var synthesis: SpeechSynthesisService

    var body: some View {
        NavigationStack {
            Form {
                Section("Voice Selection") {
                    Picker("Voice", selection: $store.settings.selectedVoiceIdentifier) {
                        Text("System Default").tag("")
                        ForEach(SpeechSynthesisService.availableEnglishVoices(), id: \.identifier) { voice in
                            Text("\(voice.name) (\(voice.language))").tag(voice.identifier)
                        }
                    }
                }

                Section("Speaking Speed & Streaming") {
                    Toggle("Stream Spoken Sentences Live", isOn: $store.settings.streamingVoiceSpeechEnabled)
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Speed")
                            Spacer()
                            Text(String(format: "%.2fx", store.settings.voiceSpeakingRate / 0.5))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $store.settings.voiceSpeakingRate, in: 0.35...0.65)
                    }
                    Button("Preview Voice") {
                        synthesis.speak(
                            "Hey there! I'm \(store.settings.companionName), ready to hang out whenever you are.",
                            voiceIdentifier: store.settings.selectedVoiceIdentifier,
                            rate: store.settings.voiceSpeakingRate
                        )
                    }
                }

                Section("Privacy") {
                    Label("Audio is never recorded to disk or run in the background.", systemImage: "lock.shield.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Voice Controls")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
