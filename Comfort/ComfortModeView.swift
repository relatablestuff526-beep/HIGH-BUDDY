import SwiftUI

public struct ComfortModeView: View {
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var conversationViewModel: ConversationViewModel
    @ObservedObject public var ambientEngine: AmbientAudioEngine
    @ObservedObject public var notificationManager: LocalNotificationManager
    public let onOpenCalmChat: () -> Void
    public let onOpenSafety: () -> Void

    @State private var quietMode: Bool = false
    @State private var reducedSensory: Bool = false
    @State private var hydrationStatusText: String?

    @MainActor
    public init(
        store: PersistenceStore,
        conversationViewModel: ConversationViewModel,
        ambientEngine: AmbientAudioEngine,
        notificationManager: LocalNotificationManager? = nil,
        onOpenCalmChat: @escaping () -> Void,
        onOpenSafety: @escaping () -> Void
    ) {
        self.store = store
        self.conversationViewModel = conversationViewModel
        self.ambientEngine = ambientEngine
        self.notificationManager = notificationManager ?? .shared
        self.onOpenCalmChat = onOpenCalmChat
        self.onOpenSafety = onOpenSafety
        self._reducedSensory = State(initialValue: store.settings.reducedSensoryComfortDefault)
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    CompanionAvatarView(
                        mood: quietMode ? .sleeping : .supportive,
                        style: store.settings.companionAppearance,
                        palette: .emeraldPulse,
                        animationIntensity: reducedSensory ? .minimal : .gentle,
                        size: 112
                    )
                    Text("Comfort Mode")
                        .font(HBTypography.heroTitle)
                        .foregroundStyle(.white)
                    Text("Slow down. Dim the noise. Everything here is gentle and unhurried.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.68))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 6)

                // Sensory toggles
                GlassCard(padding: 14) {
                    VStack(spacing: 10) {
                        Toggle(isOn: $reducedSensory) {
                            Label("Reduced Sensory Stimulation", systemImage: "eye.slash")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white)
                        }
                        .tint(HBTheme.emerald)

                        Divider().opacity(0.3)

                        Toggle(isOn: $quietMode) {
                            Label("Quiet Mode (Mute Ambient & Haptics)", systemImage: "speaker.slash")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.white)
                        }
                        .tint(HBTheme.cyan)
                        .onChange(of: quietMode) { _, muted in
                            if muted { ambientEngine.stop() }
                            HapticsManager.shared.isEnabled = !muted && store.settings.hapticsEnabled
                        }
                    }
                }

                // Core Comfort Tools
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    NavigationLink(destination: BreathingExerciseView(reducedSensory: reducedSensory)) {
                        comfortTile("Guided Breathing", subtitle: "4-4-6 gentle pace", icon: "wind", tint: HBTheme.emerald)
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: GroundingExerciseView()) {
                        comfortTile("5-4-3-2-1 Grounding", subtitle: "Anchor your senses", icon: "hand.raised.fill", tint: HBTheme.cyan)
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: BedtimeModeView(conversationViewModel: conversationViewModel, ambientEngine: ambientEngine)) {
                        comfortTile("Bedtime Mode", subtitle: "Low-light wind down", icon: "moon.zzz.fill", tint: HBTheme.violet)
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: AmbientExperienceView(audioEngine: ambientEngine, store: store)) {
                        comfortTile("Calm Soundscapes", subtitle: "Rain, ocean & wind", icon: "cloud.rain.fill", tint: HBTheme.purple)
                    }
                    .buttonStyle(.plain)
                }

                // Calm Conversation Shortcut
                PrimaryActionButton("Start a Calm Conversation", systemImage: "heart.text.square.fill", palette: .emeraldPulse) {
                    store.settings.selectedPersonalityID = BuiltInPersonality.supportiveBuddy.rawValue
                    onOpenCalmChat()
                }

                // Gentle Hydration Reminder
                GlassCard(padding: 15) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("Gentle Hydration Check-In", systemImage: "drop.fill")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.cyan)
                            Spacer()
                            if notificationManager.hydrationReminderScheduled {
                                Text("Scheduled")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(HBTheme.emerald)
                            }
                        }
                        Text("Optional single reminder in 30 minutes to take a small sip of water. Never spammy.")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.68))

                        HStack(spacing: 10) {
                            Button {
                                Task {
                                    let ok = await notificationManager.scheduleHydrationReminder(inMinutes: 30)
                                    hydrationStatusText = ok
                                        ? "Gentle water reminder set for 30 minutes from now."
                                        : "Notifications are disabled in iOS Settings. Take a sip of water anytime!"
                                }
                            } label: {
                                Text("Remind in 30m")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(HBTheme.cyan))
                            }

                            if notificationManager.hydrationReminderScheduled {
                                Button("Cancel Reminder") {
                                    notificationManager.cancelAllReminders()
                                    hydrationStatusText = "Hydration reminder canceled."
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HBTheme.amber)
                            }
                        }

                        if let hydrationStatusText {
                            Text(hydrationStatusText)
                                .font(.caption2)
                                .foregroundStyle(HBTheme.emerald)
                        }
                    }
                }

                // Easy Safety Access
                Button(action: onOpenSafety) {
                    GlassCard(padding: 14, cornerRadius: 18, glowColor: HBTheme.emerald.opacity(0.6)) {
                        HStack {
                            Image(systemName: "shield.checkered")
                                .foregroundStyle(HBTheme.emerald)
                            Text("Trusted Contact & Safety Support")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .padding()
        }
        .background(
            reducedSensory
            ? AnyView(HBTheme.oledBlack.ignoresSafeArea())
            : AnyView(AmbientGradientBackground(palette: .emeraldPulse, intensity: .gentle, calmSubdued: true))
        )
        .preferredColorScheme(.dark)
        .navigationTitle("Comfort")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            store.recordActivity(title: "Visited Comfort Mode", category: "Comfort", sfSymbol: "leaf.fill")
        }
    }

    private func comfortTile(_ title: String, subtitle: String, icon: String, tint: Color) -> some View {
        GlassCard(padding: 15, cornerRadius: 20) {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(tint)
                Text(title)
                    .font(HBTypography.cardTitle)
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
