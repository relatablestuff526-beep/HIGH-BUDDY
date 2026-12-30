import SwiftUI

public struct WordAssociationGameView: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var chain: [(speaker: String, word: String)] = [("Buddy", "Ocean")]
    @State private var inputWord: String = ""

    public init() {}

    public var body: some View {
        VStack(spacing: 14) {
            GlassCard(padding: 14) {
                HStack {
                    Label("Chain Length: \(chain.count)", systemImage: "link")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(HBTheme.cyan)
                    Spacer()
                    Button("Reset") {
                        let starts = ["Ocean", "Space", "Music", "Forest", "Dream", "Rain"]
                        chain = [("Buddy", starts.randomElement() ?? "Ocean")]
                        inputWord = ""
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(HBTheme.violet)
                }
            }
            .padding(.horizontal)

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(Array(chain.enumerated()), id: \.offset) { _, entry in
                        HStack {
                            if entry.speaker == "You" { Spacer() }
                            Text("\(entry.speaker): \(entry.word)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(entry.speaker == "You" ? .white : HBTheme.primaryText(for: colorScheme))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(
                                    Capsule().fill(entry.speaker == "You" ? HBTheme.violet : HBTheme.surface(for: colorScheme))
                                )
                            if entry.speaker != "You" { Spacer() }
                        }
                    }
                }
                .padding(.horizontal)
            }

            HStack(spacing: 10) {
                TextField("First word that comes to mind...", text: $inputWord)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { submitWord() }
                Button("Play") { submitWord() }
                    .buttonStyle(.borderedProminent)
                    .tint(HBTheme.violet)
                    .disabled(inputWord.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: .auroraViolet))
        .navigationTitle("Word Association")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func submitWord() {
        let cleaned = inputWord.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        chain.append(("You", cleaned))
        let reply = GameLogicEngines.associateWord(for: cleaned)
        chain.append(("Buddy", reply.capitalized))
        inputWord = ""
        HapticsManager.shared.tap(intensity: 0.45)
    }
}
