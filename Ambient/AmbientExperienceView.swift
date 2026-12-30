import SwiftUI

public struct AmbientExperienceView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.openURL) private var openURL
    @ObservedObject public var audioEngine: AmbientAudioEngine
    @ObservedObject public var store: PersistenceStore

    @State private var selectedTheme: AmbientVisualTheme = .auroraDrift

    public init(audioEngine: AmbientAudioEngine, store: PersistenceStore) {
        self.audioEngine = audioEngine
        self.store = store
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Visual Canvas + Live Controls
                ZStack {
                    AmbientVisualCanvas(theme: selectedTheme, isPlaying: audioEngine.isPlaying)
                        .frame(height: 210)

                    VStack(spacing: 12) {
                        Image(systemName: audioEngine.selectedSoundscape.sfSymbol)
                            .font(.system(size: 34))
                            .foregroundStyle(.white)
                        Text(audioEngine.selectedSoundscape.rawValue)
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(.white)
                        Text(audioEngine.selectedSoundscape.subtitle)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.75))

                        Button {
                            audioEngine.togglePlayback()
                            HapticsManager.shared.tap()
                            if audioEngine.isPlaying {
                                store.recordActivity(title: "Ambient: \(audioEngine.selectedSoundscape.rawValue)", category: "Ambient", sfSymbol: audioEngine.selectedSoundscape.sfSymbol)
                            }
                        } label: {
                            Label(audioEngine.isPlaying ? "Pause Soundscape" : "Play Soundscape", systemImage: audioEngine.isPlaying ? "pause.fill" : "play.fill")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.white.opacity(0.20)))
                        }
                    }
                    .padding()
                }

                if let error = audioEngine.lastError {
                    HBErrorBanner(message: error, retryTitle: "Retry") { audioEngine.start() }
                }

                // Soundscape Picker
                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Original Procedural Soundscapes (100% Offline)")
                            .font(HBTypography.cardTitle)
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))

                        ForEach(AmbientSoundscape.allCases) { scape in
                            let selected = audioEngine.selectedSoundscape == scape
                            Button {
                                audioEngine.selectedSoundscape = scape
                                if !audioEngine.isPlaying { audioEngine.start() }
                                HapticsManager.shared.selection()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: scape.sfSymbol)
                                        .font(.system(size: 18))
                                        .foregroundStyle(selected ? HBTheme.cyan : HBTheme.secondaryText(for: colorScheme))
                                        .frame(width: 34, height: 34)
                                        .background(Circle().fill((selected ? HBTheme.cyan : Color.gray).opacity(0.16)))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(scape.rawValue)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                        Text(scape.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    }
                                    Spacer()
                                    if selected {
                                        Image(systemName: audioEngine.isPlaying ? "speaker.wave.2.fill" : "checkmark.circle.fill")
                                            .foregroundStyle(HBTheme.emerald)
                                    }
                                }
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Volume & Sleep Timer & Visual Theme
                GlassCard {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("Volume", systemImage: "speaker.wave.2")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(Int(audioEngine.volume * 100))%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $audioEngine.volume, in: 0...1)
                            .tint(HBTheme.cyan)

                        Divider()

                        HStack {
                            Label("Sleep Timer", systemImage: "timer")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            if let remaining = audioEngine.timerMinutesRemaining {
                                Text("\(remaining)m left")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(HBTheme.emerald)
                            } else {
                                Text("Off")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        HStack(spacing: 8) {
                            timerPill("Off", minutes: nil)
                            timerPill("15m", minutes: 15)
                            timerPill("30m", minutes: 30)
                            timerPill("60m", minutes: 60)
                        }

                        Divider()

                        Text("Ambient Visual Backdrop")
                            .font(.subheadline.weight(.semibold))
                        Picker("Visual Theme", selection: $selectedTheme) {
                            ForEach(AmbientVisualTheme.allCases) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }

                // External Music Services
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Open Your Music App", systemImage: "music.note.list")
                            .font(HBTypography.cardTitle)
                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                        Text("Play your own playlists in your preferred music service while hanging out with HIGH BUDDY.")
                            .font(.caption)
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))

                        HStack(spacing: 10) {
                            ForEach(ExternalMusicService.allCases) { service in
                                Button {
                                    if let appURL = service.appURL, UIApplication.shared.canOpenURL(appURL) {
                                        openURL(appURL)
                                    } else {
                                        openURL(service.fallbackWebURL)
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: service.sfSymbol)
                                            .font(.system(size: 18))
                                            .foregroundStyle(HBTheme.violet)
                                        Text(service.rawValue)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 14)
                                            .fill(HBTheme.elevatedSurface(for: colorScheme))
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette, calmSubdued: true))
        .navigationTitle("Ambient Space")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func timerPill(_ label: String, minutes: Int?) -> some View {
        let active = audioEngine.timerMinutesRemaining == minutes
        return Button {
            audioEngine.setSleepTimer(minutes: minutes)
            HapticsManager.shared.selection()
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : HBTheme.primaryText(for: colorScheme))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(active ? HBTheme.violet : HBTheme.elevatedSurface(for: colorScheme))
                )
        }
        .buttonStyle(.plain)
    }
}
