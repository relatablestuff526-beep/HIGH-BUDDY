import SwiftUI

public struct PersonalityPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onSelect: ((CompanionPersonality) -> Void)?

    @State private var showCustomEditor = false

    public init(store: PersistenceStore, onSelect: ((CompanionPersonality) -> Void)? = nil) {
        self.store = store
        self.onSelect = onSelect
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(PersonalityCatalog.allPersonalities(custom: store.settings.customPersonality)) { personality in
                        let isSelected = store.settings.selectedPersonalityID == personality.id
                        let accent = HBTheme.color(fromHex: personality.accentHex)

                        Button {
                            store.settings.selectedPersonalityID = personality.id
                            store.settings.voiceSpeakingRate = personality.speakingRate
                            if let voice = personality.preferredVoiceIdentifier {
                                store.settings.selectedVoiceIdentifier = voice
                            }
                            HapticsManager.shared.selection()
                            onSelect?(personality)
                            if !personality.isCustom {
                                dismiss()
                            }
                        } label: {
                            GlassCard(padding: 15, cornerRadius: 20, glowColor: isSelected ? accent : nil) {
                                HStack(spacing: 14) {
                                    Image(systemName: personality.sfSymbol)
                                        .font(.system(size: 22, weight: .semibold))
                                        .foregroundStyle(accent)
                                        .frame(width: 48, height: 48)
                                        .background(RoundedRectangle(cornerRadius: 14).fill(accent.opacity(0.16)))

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(personality.name)
                                                .font(HBTypography.cardTitle)
                                                .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                            if isSelected {
                                                Image(systemName: "checkmark.seal.fill")
                                                    .foregroundStyle(accent)
                                            }
                                            Spacer()
                                            if personality.isCustom {
                                                Button("Customize") {
                                                    showCustomEditor = true
                                                }
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(HBTheme.cyan)
                                            }
                                        }
                                        Text(personality.tagline)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(accent)
                                        Text(personality.description)
                                            .font(.caption)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(AmbientGradientBackground(palette: store.settings.accentPalette))
            .navigationTitle("Companion Personalities")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Customize") { showCustomEditor = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showCustomEditor) {
                CustomPersonalityEditorView(store: store)
            }
        }
    }
}
