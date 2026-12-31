import SwiftUI

public struct HomeDashboardView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var companionState: CompanionStateController
    @ObservedObject public var sessionManager: SessionManager

    public let activeModelName: String
    public let modelLoadState: AIModelLoadState
    public let onOpenChat: (String?) -> Void
    public let onOpenVoice: () -> Void
    public let onOpenComfort: () -> Void
    public let onOpenEntertainment: () -> Void
    public let onOpenSafety: () -> Void
    public let onOpenSessions: () -> Void
    public let onOpenAmbient: () -> Void
    public let onOpenModelLibrary: () -> Void

    @State private var showPersonalityPicker = false

    public init(
        store: PersistenceStore,
        companionState: CompanionStateController,
        sessionManager: SessionManager,
        activeModelName: String = "Local LLM",
        modelLoadState: AIModelLoadState = .unloaded,
        onOpenChat: @escaping (String?) -> Void,
        onOpenVoice: @escaping () -> Void,
        onOpenComfort: @escaping () -> Void,
        onOpenEntertainment: @escaping () -> Void,
        onOpenSafety: @escaping () -> Void,
        onOpenSessions: @escaping () -> Void,
        onOpenAmbient: @escaping () -> Void,
        onOpenModelLibrary: @escaping () -> Void = {}
    ) {
        self.store = store
        self.companionState = companionState
        self.sessionManager = sessionManager
        self.activeModelName = activeModelName
        self.modelLoadState = modelLoadState
        self.onOpenChat = onOpenChat
        self.onOpenVoice = onOpenVoice
        self.onOpenComfort = onOpenComfort
        self.onOpenEntertainment = onOpenEntertainment
        self.onOpenSafety = onOpenSafety
        self.onOpenSessions = onOpenSessions
        self.onOpenAmbient = onOpenAmbient
        self.onOpenModelLibrary = onOpenModelLibrary
    }

    private var activePersonality: CompanionPersonality {
        PersonalityCatalog.resolve(id: store.settings.selectedPersonalityID, custom: store.settings.customPersonality)
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Hero Companion Card
                GlassCard(padding: 20, cornerRadius: 28, glowColor: HBTheme.primaryAccent(for: store.settings.accentPalette)) {
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(DateFormatting.timeOfDayGreeting())
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(HBTheme.cyan)
                                Text("HIGH BUDDY")
                                    .font(HBTypography.heroTitle)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                            }
                            Spacer()
                            Button(action: onOpenSafety) {
                                Label("Safety", systemImage: "shield.checkered")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(HBTheme.emerald)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Capsule().fill(HBTheme.emerald.opacity(0.16)))
                            }
                        }

                        CompanionAvatarView(
                            mood: companionState.currentMood,
                            style: store.settings.companionAppearance,
                            palette: store.settings.accentPalette,
                            animationIntensity: store.settings.animationIntensity,
                            size: 142
                        )
                        .onTapGesture {
                            let cycle: [CompanionMood] = [.happy, .curious, .relaxed, .supportive, .sleeping]
                            let next = cycle[( (cycle.firstIndex(of: companionState.currentMood) ?? 0) + 1 ) % cycle.count]
                            companionState.setMood(next)
                            HapticsManager.shared.tap(intensity: 0.45)
                        }

                        VStack(spacing: 6) {
                            Text("\(store.settings.companionName) • \(companionState.statusLine)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                            HStack(spacing: 8) {
                                Button {
                                    showPersonalityPicker = true
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: activePersonality.sfSymbol)
                                        Text(activePersonality.name)
                                        Image(systemName: "chevron.down").font(.caption2)
                                    }
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(HBTheme.color(fromHex: activePersonality.accentHex))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(HBTheme.color(fromHex: activePersonality.accentHex).opacity(0.15)))
                                }

                                Button(action: onOpenModelLibrary) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "cpu.fill")
                                        Text(activeModelName)
                                            .lineLimit(1)
                                    }
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(HBTheme.cyan)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(HBTheme.cyan.opacity(0.14)))
                                }
                                .accessibilityIdentifier("dashboard-model-library-button")
                            }
                        }

                        // Primary Text & Voice Launchers
                        HStack(spacing: 12) {
                            Button {
                                HapticsManager.shared.tap()
                                onOpenChat(nil)
                            } label: {
                                Label("Text Chat", systemImage: "bubble.left.and.bubble.right.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 16).fill(HBTheme.violet))
                            }
                            .buttonStyle(.plain)

                            Button {
                                HapticsManager.shared.tap()
                                onOpenVoice()
                            } label: {
                                Label("Voice Chat", systemImage: "waveform.circle.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(LinearGradient(colors: [HBTheme.cyan, HBTheme.emerald], startPoint: .leading, endPoint: .trailing))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Local AI Runtime Quick Card
                Button(action: onOpenModelLibrary) {
                    GlassCard(padding: 14, cornerRadius: 20, glowColor: HBTheme.cyan.opacity(0.45)) {
                        HStack(spacing: 12) {
                            Image(systemName: "cpu.fill")
                                .font(.title2)
                                .foregroundStyle(HBTheme.cyan)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("On-Device AI • \(activeModelName)")
                                    .font(HBTypography.cardTitle)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                Text(modelLoadState.displayText)
                                    .font(.caption)
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text("Models")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(HBTheme.cyan)
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }
                    }
                }
                .buttonStyle(.plain)

                // Comfort & Ambient & Session Shortcuts
                HStack(spacing: 12) {
                    quickShortcutCard("Comfort Mode", subtitle: "Breathe & unwind", icon: "leaf.fill", tint: HBTheme.emerald, action: onOpenComfort)
                    quickShortcutCard("Ambient", subtitle: "Rain & ocean", icon: "cloud.rain.fill", tint: HBTheme.cyan, action: onOpenAmbient)
                }

                // Optional Session Status Card
                if store.settings.sessionTrackingEnabled {
                    Button(action: onOpenSessions) {
                        GlassCard(padding: 15, cornerRadius: 20, glowColor: sessionManager.activeSession != nil ? HBTheme.emerald : nil) {
                            HStack(spacing: 12) {
                                Image(systemName: sessionManager.activeSession != nil ? "record.circle.fill" : "clock.fill")
                                    .font(.title2)
                                    .foregroundStyle(sessionManager.activeSession != nil ? HBTheme.emerald : HBTheme.violet)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(sessionManager.activeSession != nil ? "Active Private Session" : "Optional Session Check-In")
                                        .font(HBTypography.cardTitle)
                                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                    if let active = sessionManager.activeSession {
                                        Text("\(active.moodCheckIn.rawValue) • \(DateFormatting.durationString(sessionManager.elapsedSeconds))")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(HBTheme.emerald)
                                    } else {
                                        Text("Log mood, duration & private notes locally")
                                            .font(.caption)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    }
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }

                // Entertainment Suggestions
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Fun Right Now")
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                        Spacer()
                        Button("See All", action: onOpenEntertainment)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.cyan)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            suggestionPill("Weird Fact", prompt: "Tell me a weird fact!", icon: "sparkles", tint: HBTheme.cyan)
                            suggestionPill("Would You Rather", prompt: "Give me a Would You Rather!", icon: "arrow.left.arrow.right", tint: HBTheme.purple)
                            suggestionPill("Tell a Joke", prompt: "Tell me a funny joke!", icon: "theatermasks.fill", tint: HBTheme.amber)
                            suggestionPill("Mini Story", prompt: "Start a short imaginative story!", icon: "book.pages.fill", tint: HBTheme.emerald)
                        }
                    }
                }

                // Recently Used Activities
                if !store.recentActivities.isEmpty {
                    GlassCard(padding: 15, cornerRadius: 20) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Recently Used")
                                .font(HBTypography.cardTitle)
                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                            ForEach(store.recentActivities.prefix(4)) { activity in
                                HStack(spacing: 10) {
                                    Image(systemName: activity.sfSymbol)
                                        .font(.caption)
                                        .foregroundStyle(HBTheme.cyan)
                                        .frame(width: 26, height: 26)
                                        .background(Circle().fill(HBTheme.cyan.opacity(0.14)))
                                    Text(activity.title)
                                        .font(.footnote.weight(.medium))
                                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                    Spacer()
                                    Text(DateFormatting.relativeDate(activity.timestamp))
                                        .font(.caption2)
                                        .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(
            AmbientGradientBackground(
                palette: store.settings.accentPalette,
                intensity: store.settings.animationIntensity
            )
        )
        .sheet(isPresented: $showPersonalityPicker) {
            PersonalityPickerView(store: store)
        }
    }

    private func quickShortcutCard(_ title: String, subtitle: String, icon: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            HapticsManager.shared.tap()
            action()
        } label: {
            GlassCard(padding: 15, cornerRadius: 20, glowColor: tint.opacity(0.5)) {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(tint)
                    Text(title)
                        .font(HBTypography.cardTitle)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }

    private func suggestionPill(_ title: String, prompt: String, icon: String, tint: Color) -> some View {
        Button {
            HapticsManager.shared.tap()
            onOpenChat(prompt)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .background(
                Capsule()
                    .fill(HBTheme.surface(for: colorScheme))
                    .overlay(Capsule().strokeBorder(tint.opacity(0.35), lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
    }
}
