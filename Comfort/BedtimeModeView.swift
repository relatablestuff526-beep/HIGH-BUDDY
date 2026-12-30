import SwiftUI

public struct BedtimeModeView: View {
    @ObservedObject public var conversationViewModel: ConversationViewModel
    @ObservedObject public var ambientEngine: AmbientAudioEngine

    @State private var bedtimeMessage: String = ""
    @State private var lastReply: String = "Hey — lights low, zero rush. Whenever your thoughts feel busy tonight, drop them here or turn on soft rain for 15 minutes."

    public init(conversationViewModel: ConversationViewModel, ambientEngine: AmbientAudioEngine) {
        self.conversationViewModel = conversationViewModel
        self.ambientEngine = ambientEngine
    }

    public var body: some View {
        VStack(spacing: 20) {
            CompanionAvatarView(
                mood: .sleeping,
                style: conversationViewModel.store.settings.companionAppearance,
                palette: .twilightPrism,
                animationIntensity: .minimal,
                size: 118
            )
            .padding(.top, 12)

            GlassCard(padding: 18, cornerRadius: 22) {
                Text(lastReply)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 10) {
                Button {
                    ambientEngine.selectedSoundscape = .rain
                    ambientEngine.volume = 0.35
                    ambientEngine.setSleepTimer(minutes: 15)
                } label: {
                    Label("Rain 15m", systemImage: "cloud.rain.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }

                Button {
                    ambientEngine.selectedSoundscape = .ocean
                    ambientEngine.volume = 0.35
                    ambientEngine.setSleepTimer(minutes: 30)
                } label: {
                    Label("Ocean 30m", systemImage: "water.waves")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                }

                if ambientEngine.isPlaying {
                    Button("Stop") { ambientEngine.stop() }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(HBTheme.amber)
                }
            }

            Spacer()

            HStack(spacing: 10) {
                TextField("Quiet bedtime thought...", text: $bedtimeMessage)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 18).fill(Color.white.opacity(0.08)))
                    .foregroundStyle(.white)
                    .onSubmit { sendBedtimeThought() }

                Button {
                    sendBedtimeThought()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(HBTheme.violet)
                }
                .disabled(bedtimeMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding()
        .background(HBTheme.oledBlack.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .navigationTitle("Bedtime Mode")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sendBedtimeThought() {
        let text = bedtimeMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        bedtimeMessage = ""
        Task {
            await conversationViewModel.sendMessage(text, isComfortMode: true)
            if let reply = conversationViewModel.activeConversation?.messages.last(where: { $0.role == .assistant }) {
                lastReply = reply.content
            }
        }
    }
}
