import SwiftUI

public struct SessionsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var sessionManager: SessionManager
    @ObservedObject public var store: PersistenceStore

    @State private var selectedMood: SessionMoodCheckIn = .calm
    @State private var hydrationReminder: Bool = true
    @State private var activeNotes: String = ""

    public init(sessionManager: SessionManager, store: PersistenceStore) {
        self.sessionManager = sessionManager
        self.store = store
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !store.settings.sessionTrackingEnabled {
                    HBEmptyStateView(
                        icon: "clock.badge.xmark",
                        title: "Session Tracking Is Disabled",
                        message: "You chose to keep session tracking turned off. You can enable it anytime here or in Settings.",
                        actionTitle: "Enable Private Sessions"
                    ) {
                        store.settings.sessionTrackingEnabled = true
                    }
                } else {
                    if let active = sessionManager.activeSession {
                        activeSessionCard(active)
                    } else {
                        startSessionCard
                    }

                    // History Section
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Private Session History")
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                        let completed = store.sessions.filter { !$0.isActive }
                        if completed.isEmpty {
                            GlassCard {
                                Text("Your completed session summaries and personal notes appear here privately on this device.")
                                    .font(.footnote)
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        } else {
                            ForEach(completed) { session in
                                GlassCard(padding: 14) {
                                    VStack(alignment: .leading, spacing: 6) {
                                        HStack {
                                            Label(session.moodCheckIn.rawValue, systemImage: session.moodCheckIn.sfSymbol)
                                                .font(.subheadline.weight(.bold))
                                                .foregroundStyle(HBTheme.cyan)
                                            Spacer()
                                            Text(DateFormatting.durationString(session.durationSeconds))
                                                .font(.caption.monospacedDigit())
                                                .foregroundStyle(HBTheme.emerald)
                                            Button {
                                                sessionManager.deleteSession(id: session.id)
                                            } label: {
                                                Image(systemName: "trash")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                        Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption2)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                        if !session.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                            Text(session.notes)
                                                .font(.footnote)
                                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Private Sessions")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if let current = sessionManager.activeSession {
                activeNotes = current.notes
                selectedMood = current.moodCheckIn
            }
        }
    }

    private var startSessionCard: some View {
        GlassCard(padding: 18, cornerRadius: 22, glowColor: HBTheme.violet) {
            VStack(alignment: .leading, spacing: 14) {
                Label("Optional Check-In Session", systemImage: "sparkles")
                    .font(HBTypography.cardTitle)
                    .foregroundStyle(HBTheme.violet)

                Text("Track time peacefully, check in with your mood, and keep private personal reflections — stored strictly on this iPhone.")
                    .font(.caption)
                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                Text("How are you feeling right now?")
                    .font(.caption.weight(.semibold))

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(SessionMoodCheckIn.allCases) { mood in
                        let picked = selectedMood == mood
                        Button {
                            selectedMood = mood
                            HapticsManager.shared.selection()
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: mood.sfSymbol)
                                Text(mood.rawValue)
                                    .font(.caption2.weight(.semibold))
                            }
                            .foregroundStyle(picked ? .white : HBTheme.primaryText(for: colorScheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 12).fill(picked ? HBTheme.violet : HBTheme.elevatedSurface(for: colorScheme)))
                        }
                        .buttonStyle(.plain)
                    }
                }

                Toggle("Gentle 30m hydration reminder", isOn: $hydrationReminder)
                    .font(.subheadline)
                    .tint(HBTheme.cyan)

                PrimaryActionButton("Start Session", systemImage: "play.fill", palette: store.settings.accentPalette) {
                    sessionManager.startSession(mood: selectedMood, hydrationReminder: hydrationReminder)
                    activeNotes = ""
                }
            }
        }
    }

    private func activeSessionCard(_ session: CompanionSession) -> some View {
        GlassCard(padding: 18, cornerRadius: 22, glowColor: HBTheme.emerald) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("Session Active", systemImage: "record.circle")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(HBTheme.emerald)
                    Spacer()
                    Text(DateFormatting.durationString(sessionManager.elapsedSeconds))
                        .font(.title3.monospacedDigit().bold())
                        .foregroundStyle(HBTheme.cyan)
                }

                Picker("Current Mood", selection: $selectedMood) {
                    ForEach(SessionMoodCheckIn.allCases) { mood in
                        Text(mood.rawValue).tag(mood)
                    }
                }
                .onChange(of: selectedMood) { _, newMood in
                    sessionManager.updateActiveSession(mood: newMood)
                }

                TextField("Personal notes or reflections...", text: $activeNotes, axis: .vertical)
                    .lineLimit(2...5)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: activeNotes) { _, newNotes in
                        sessionManager.updateActiveSession(notes: newNotes)
                    }

                Button {
                    sessionManager.endActiveSession()
                    HapticsManager.shared.success()
                } label: {
                    Label("End Session & Save Summary", systemImage: "stop.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.emerald))
                }
            }
        }
    }
}
