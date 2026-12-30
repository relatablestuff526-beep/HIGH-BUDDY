import SwiftUI

public struct ConversationStartersView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore
    public let onSelectStarter: (String) -> Void

    public init(store: PersistenceStore, onSelectStarter: @escaping (String) -> Void) {
        self.store = store
        self.onSelectStarter = onSelectStarter
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(EntertainmentContentEngine.conversationStarters, id: \.self) { starter in
                    Button {
                        HapticsManager.shared.tap()
                        onSelectStarter(starter)
                    } label: {
                        GlassCard(padding: 16, cornerRadius: 18) {
                            HStack(spacing: 12) {
                                Image(systemName: "bubble.left.and.text.bubble.right.fill")
                                    .foregroundStyle(HBTheme.cyan)
                                Text(starter)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "arrow.up.right.circle.fill")
                                    .foregroundStyle(HBTheme.violet)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle("Conversation Starters")
        .navigationBarTitleDisplayMode(.inline)
    }
}
