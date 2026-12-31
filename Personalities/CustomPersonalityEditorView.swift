import SwiftUI
import AVFoundation

public struct CustomPersonalityEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject public var store: PersistenceStore

    @State private var draft: CompanionPersonality

    public init(store: PersistenceStore) {
        self.store = store
        self._draft = State(initialValue: store.settings.customPersonality)
    }

    private var englishVoices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .sorted { $0.name < $1.name }
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("Personality Name", text: $draft.name)
                    TextField("Tagline", text: $draft.tagline)
                }

                Section("Conversation Style") {
                    traitSlider("Humor", value: $draft.humor, low: "Serious", high: "Playful")
                    traitSlider("Conversation Energy", value: $draft.energy, low: "Mellow", high: "Lively")
                    traitSlider("Formality", value: $draft.formality, low: "Super Casual", high: "Articulate")
                    traitSlider("Curiosity", value: $draft.curiosity, low: "Chill", high: "Deep Explorer")
                    traitSlider("Creativity", value: $draft.creativity, low: "Grounded", high: "Imaginative")
                    traitSlider("Emotional Warmth", value: $draft.emotionalWarmth, low: "Cool-Headed", high: "Deeply Warm")
                    traitSlider("Conversational Initiative", value: $draft.conversationalInitiative, low: "Follows Lead", high: "Proactive")
                    traitSlider("Enthusiasm", value: $draft.conversationalEnthusiasm, low: "Understated", high: "Upbeat")
                    traitSlider("Personality Intensity", value: $draft.personalityIntensity, low: "Subtle", high: "Strong")

                    Picker("Verbosity", selection: $draft.responseLength) {
                        ForEach(ResponseLengthPreference.allCases) { pref in
                            Text(pref.displayName).tag(pref)
                        }
                    }
                }

                Section("Voice & Pacing") {
                    Picker("Preferred Voice", selection: Binding(
                        get: { draft.preferredVoiceIdentifier ?? "" },
                        set: { draft.preferredVoiceIdentifier = $0.isEmpty ? nil : $0 }
                    )) {
                        Text("System Default").tag("")
                        ForEach(englishVoices, id: \.identifier) { voice in
                            Text("\(voice.name) (\(voice.language))").tag(voice.identifier)
                        }
                    }

                    VStack(alignment: .leading) {
                        HStack {
                            Text("Speaking Speed")
                            Spacer()
                            Text(String(format: "%.2fx", draft.speakingRate / 0.5))
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $draft.speakingRate, in: 0.35...0.65)
                    }
                }

                Section {
                    Button {
                        store.settings.customPersonality = draft
                        store.settings.selectedPersonalityID = draft.id
                        store.settings.voiceSpeakingRate = draft.speakingRate
                        if let voice = draft.preferredVoiceIdentifier {
                            store.settings.selectedVoiceIdentifier = voice
                        }
                        HapticsManager.shared.success()
                        dismiss()
                    } label: {
                        Text("Save & Activate Custom Personality")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .navigationTitle("Custom Personality")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func traitSlider(_ title: String, value: Binding<Double>, low: String, high: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: 0...1)
            HStack {
                Text(low).font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Text(high).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}
