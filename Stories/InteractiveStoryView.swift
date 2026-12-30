import SwiftUI

public struct InteractiveStoryView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var store: PersistenceStore

    @State private var activeStory: InteractiveStory?
    @State private var currentNodeID: String = "start"
    @State private var pathHistory: [String] = []
    @State private var selectedGenre: StoryGenre? = nil

    public init(store: PersistenceStore) {
        self.store = store
    }

    private var filteredStories: [InteractiveStory] {
        guard let selectedGenre else { return InteractiveStoriesCatalog.stories }
        return InteractiveStoriesCatalog.stories.filter { $0.genre == selectedGenre }
    }

    public var body: some View {
        ScrollView {
            if let story = activeStory, let node = story.nodes[currentNodeID] {
                storyPlayerView(story: story, node: node)
                    .padding()
            } else {
                storyLibraryView
                    .padding()
            }
        }
        .background(AmbientGradientBackground(palette: store.settings.accentPalette))
        .navigationTitle(activeStory?.title ?? "Interactive Stories")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if activeStory != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Stories") {
                        activeStory = nil
                    }
                }
            }
        }
    }

    private var storyLibraryView: some View {
        VStack(spacing: 16) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    genrePill("All", selected: selectedGenre == nil) { selectedGenre = nil }
                    ForEach(StoryGenre.allCases) { genre in
                        genrePill(genre.rawValue, selected: selectedGenre == genre) { selectedGenre = genre }
                    }
                }
            }

            ForEach(filteredStories) { story in
                Button {
                    activeStory = story
                    currentNodeID = story.startNodeID
                    pathHistory = [story.startNodeID]
                    store.recordActivity(title: "Story: \(story.title)", category: "Stories", sfSymbol: story.genre.sfSymbol)
                    HapticsManager.shared.tap()
                } label: {
                    GlassCard(padding: 16, cornerRadius: 20) {
                        HStack(spacing: 14) {
                            Image(systemName: story.genre.sfSymbol)
                                .font(.title2)
                                .foregroundStyle(HBTheme.purple)
                                .frame(width: 48, height: 48)
                                .background(RoundedRectangle(cornerRadius: 14).fill(HBTheme.purple.opacity(0.16)))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(story.genre.rawValue.uppercased())
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(HBTheme.cyan)
                                Text(story.title)
                                    .font(HBTypography.cardTitle)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                                Text(story.synopsis)
                                    .font(.caption)
                                    .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func storyPlayerView(story: InteractiveStory, node: StoryNode) -> some View {
        VStack(spacing: 18) {
            GlassCard(padding: 20, cornerRadius: 24, glowColor: node.isEnding ? HBTheme.emerald : HBTheme.purple) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Label(story.genre.rawValue, systemImage: story.genre.sfSymbol)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(HBTheme.cyan)
                        Spacer()
                        Text("Chapter \(pathHistory.count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                    }

                    if let endingTitle = node.endingTitle {
                        Text(endingTitle)
                            .font(HBTypography.sectionTitle)
                            .foregroundStyle(HBTheme.emerald)
                    }

                    Text(node.text)
                        .font(.body)
                        .lineSpacing(5)
                        .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                }
            }

            if node.isEnding {
                HStack(spacing: 12) {
                    PrimaryActionButton("Replay for Another Ending", systemImage: "arrow.counterclockwise", palette: .auroraViolet) {
                        currentNodeID = story.startNodeID
                        pathHistory = [story.startNodeID]
                    }
                }
                Button("Back to Story Library") {
                    activeStory = nil
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(HBTheme.cyan)
            } else {
                VStack(spacing: 10) {
                    ForEach(node.choices) { choice in
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                currentNodeID = choice.nextNodeID
                                pathHistory.append(choice.nextNodeID)
                            }
                            HapticsManager.shared.tap()
                        } label: {
                            HStack {
                                Text(choice.label)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "arrow.right.circle.fill")
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(HBTheme.accentGradient(for: store.settings.accentPalette))
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    if pathHistory.count > 1 {
                        Button {
                            pathHistory.removeLast()
                            if let prev = pathHistory.last {
                                currentNodeID = prev
                            }
                        } label: {
                            Label("Step Back", systemImage: "arrow.uturn.backward")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HBTheme.secondaryText(for: colorScheme))
                        }
                        .padding(.top, 4)
                    }
                }
            }
        }
    }

    private func genrePill(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(selected ? .white : HBTheme.primaryText(for: colorScheme))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(selected ? HBTheme.purple : HBTheme.surface(for: colorScheme)))
        }
        .buttonStyle(.plain)
    }
}
