import SwiftUI
import UniformTypeIdentifiers

public struct SettingsView: View {
    @ObservedObject public var store: PersistenceStore
    @ObservedObject public var biometricAuth: BiometricAuthService
    public let providerRegistry: AIProviderRegistry

    @State private var showPersonalityPicker = false
    @State private var showTrustedContact = false
    @State private var showWipeConfirmation = false
    @State private var showDeleteChatsConfirmation = false
    @State private var exportURL: URL?
    @State private var showImporter = false
    @State private var statusAlertMessage: String?

    public init(
        store: PersistenceStore,
        biometricAuth: BiometricAuthService,
        providerRegistry: AIProviderRegistry
    ) {
        self.store = store
        self.biometricAuth = biometricAuth
        self.providerRegistry = providerRegistry
    }

    public var body: some View {
        Form {
            // Companion Identity
            Section("Companion") {
                HStack {
                    Text("Companion Name")
                    Spacer()
                    TextField("Buddy", text: $store.settings.companionName)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.secondary)
                }

                Picker("Appearance Style", selection: $store.settings.companionAppearance) {
                    ForEach(CompanionAppearanceStyle.allCases) { style in
                        Text(style.rawValue).tag(style)
                    }
                }

                Button {
                    showPersonalityPicker = true
                } label: {
                    HStack {
                        Text("Active Personality")
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(PersonalityCatalog.resolve(id: store.settings.selectedPersonalityID, custom: store.settings.customPersonality).name)
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Picker("Default Conversation Mode", selection: $store.settings.defaultConversationMode) {
                    ForEach(DefaultConversationMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
            }

            // Voice & Audio
            Section("Voice & Audio") {
                Picker("Voice", selection: $store.settings.selectedVoiceIdentifier) {
                    Text("System Default").tag("")
                    ForEach(SpeechSynthesisService.availableEnglishVoices(), id: \.identifier) { voice in
                        Text("\(voice.name) (\(voice.language))").tag(voice.identifier)
                    }
                }

                VStack(alignment: .leading) {
                    HStack {
                        Text("Speaking Speed")
                        Spacer()
                        Text(String(format: "%.2fx", store.settings.voiceSpeakingRate / 0.5))
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $store.settings.voiceSpeakingRate, in: 0.35...0.65)
                }

                Toggle("Hands-Free Voice Mode", isOn: $store.settings.handsFreeVoiceEnabled)
                Toggle("Haptic Feedback", isOn: $store.settings.hapticsEnabled)
                Toggle("Sound Effects", isOn: $store.settings.soundEffectsEnabled)
            }

            // Appearance & Accessibility
            Section("Appearance & Accessibility") {
                Picker("Theme", selection: $store.settings.appearanceMode) {
                    ForEach(AppAppearanceMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }

                Picker("Accent Palette", selection: $store.settings.accentPalette) {
                    ForEach(AccentPalette.allCases) { palette in
                        Text(palette.rawValue).tag(palette)
                    }
                }

                Picker("Animation Intensity", selection: $store.settings.animationIntensity) {
                    ForEach(AnimationIntensity.allCases) { level in
                        Text(level.rawValue).tag(level)
                    }
                }

                Toggle("Reduced Sensory Default in Comfort Mode", isOn: $store.settings.reducedSensoryComfortDefault)
            }

            // On-Device Intelligence Transparency
            Section {
                ForEach(providerRegistry.statusSummaries(), id: \.name) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(item.name)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(item.available ? "Active" : "Fallback")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(item.available ? HBTheme.emerald : HBTheme.amber)
                        }
                        Text(item.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("On-Device Intelligence Status")
            } footer: {
                Text("HIGH BUDDY never sends private chats to cloud AI servers and clearly badges every reply's real source.")
            }

            // Privacy, Security & Sessions
            Section("Privacy, Security & Safety") {
                Toggle("Lock App with \(biometricAuth.availableBiometry.rawValue)", isOn: $store.settings.biometricLockEnabled)
                Toggle("Optional Private Session Tracking", isOn: $store.settings.sessionTrackingEnabled)
                Toggle("Allow Optional Public API Lookups", isOn: $store.settings.allowPublicAPIIntegrations)

                Button {
                    showTrustedContact = true
                } label: {
                    HStack {
                        Text("Trusted Safety Contact")
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(store.settings.trustedContact.isConfigured ? store.settings.trustedContact.name : "Not Set")
                            .foregroundStyle(.secondary)
                    }
                }

                NavigationLink("Privacy Guarantees & Permissions") {
                    List(PrivacyAuditInfo.guarantees) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Label(item.title, systemImage: item.sfSymbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(HBTheme.emerald)
                            Text(item.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .navigationTitle("Privacy & Security")
                }
            }

            // Data Management (Export / Import / Delete)
            Section("Your Local Data") {
                Button {
                    do {
                        exportURL = try DataExportService.writeTemporaryBackupFile(from: store)
                    } catch {
                        statusAlertMessage = "Export failed: \(error.localizedDescription)"
                    }
                } label: {
                    Label("Export Local Backup (JSON)", systemImage: "square.and.arrow.up")
                }

                if let exportURL {
                    ShareLink(item: exportURL) {
                        Label("Share Exported Backup File", systemImage: "doc.badge.arrow.up")
                            .foregroundStyle(HBTheme.cyan)
                    }
                }

                Button {
                    showImporter = true
                } label: {
                    Label("Import Backup (JSON)", systemImage: "square.and.arrow.down")
                }

                Button(role: .destructive) {
                    showDeleteChatsConfirmation = true
                } label: {
                    Label("Delete All Conversations", systemImage: "trash")
                }

                Button(role: .destructive) {
                    showWipeConfirmation = true
                } label: {
                    Label("Erase All Local Data & Reset", systemImage: "exclamationmark.triangle")
                }
            }

            Section {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0 (Local-First)")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showPersonalityPicker) {
            PersonalityPickerView(store: store)
        }
        .sheet(isPresented: $showTrustedContact) {
            TrustedContactSheet(store: store)
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                do {
                    let data = try Data(contentsOf: url)
                    let payload = try DataExportService.importJSON(data, into: store)
                    statusAlertMessage = "Imported \(payload.conversations.count) conversations, \(payload.sessions.count) sessions, and \(payload.favorites.count) favorites."
                } catch {
                    statusAlertMessage = error.localizedDescription
                }
            case .failure(let error):
                statusAlertMessage = "Import canceled: \(error.localizedDescription)"
            }
        }
        .confirmationDialog("Delete all conversations?", isPresented: $showDeleteChatsConfirmation, titleVisibility: .visible) {
            Button("Delete All Conversations", role: .destructive) {
                store.deleteAllConversations()
                HapticsManager.shared.warning()
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Erase all local data?", isPresented: $showWipeConfirmation, titleVisibility: .visible) {
            Button("Erase Everything", role: .destructive) {
                store.wipeAllLocalData()
                LocalNotificationManager.shared.cancelAllReminders()
                HapticsManager.shared.warning()
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Local Backup", isPresented: Binding(
            get: { statusAlertMessage != nil },
            set: { if !$0 { statusAlertMessage = nil } }
        )) {
            Button("OK") { statusAlertMessage = nil }
        } message: {
            Text(statusAlertMessage ?? "")
        }
    }
}
