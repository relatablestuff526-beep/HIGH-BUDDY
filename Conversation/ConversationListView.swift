import SwiftUI

public struct ConversationListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var viewModel: ConversationViewModel

    @State private var renamingThread: ConversationThread?
    @State private var renameText: String = ""

    public init(viewModel: ConversationViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        NavigationStack {
            List {
                if viewModel.filteredConversations.isEmpty {
                    HBEmptyStateView(
                        icon: "bubble.left.and.bubble.right",
                        title: viewModel.searchText.isEmpty ? "No Conversations Yet" : "No Matching Chats",
                        message: viewModel.searchText.isEmpty
                            ? "Start a fresh hangout with \(viewModel.store.settings.companionName)."
                            : "Try searching for a different keyword.",
                        actionTitle: "New Conversation"
                    ) {
                        viewModel.startNewConversation()
                        dismiss()
                    }
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(viewModel.filteredConversations) { thread in
                        Button {
                            viewModel.selectConversation(thread.id)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                let personality = PersonalityCatalog.resolve(
                                    id: thread.personalityID,
                                    custom: viewModel.store.settings.customPersonality
                                )
                                Image(systemName: personality.sfSymbol)
                                    .font(.system(size: 18))
                                    .foregroundStyle(HBTheme.color(fromHex: personality.accentHex))
                                    .frame(width: 36, height: 36)
                                    .background(Circle().fill(HBTheme.color(fromHex: personality.accentHex).opacity(0.16)))

                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(thread.title)
                                            .font(HBTypography.cardTitle)
                                            .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                            .lineLimit(1)
                                        Spacer()
                                        Text(DateFormatting.relativeDate(thread.updatedAt))
                                            .font(.caption2)
                                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    }
                                    Text(thread.previewText)
                                        .font(.caption)
                                        .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                viewModel.deleteConversation(thread.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            Button {
                                renamingThread = thread
                                renameText = thread.title
                            } label: {
                                Label("Rename", systemImage: "pencil")
                            }
                            .tint(HBTheme.cyan)
                        }
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search conversations...")
            .navigationTitle("Conversations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        viewModel.startNewConversation()
                        dismiss()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                }
            }
            .alert("Rename Conversation", isPresented: Binding(
                get: { renamingThread != nil },
                set: { if !$0 { renamingThread = nil } }
            )) {
                TextField("Title", text: $renameText)
                Button("Save") {
                    if let thread = renamingThread {
                        viewModel.store.renameConversation(conversationID: thread.id, title: renameText)
                    }
                    renamingThread = nil
                }
                Button("Cancel", role: .cancel) { renamingThread = nil }
            }
        }
    }
}
