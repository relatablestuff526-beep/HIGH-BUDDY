import SwiftUI

public struct MemoryCenterView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject public var memoryManager: MemoryManager
    @ObservedObject public var store: PersistenceStore

    @State private var searchText: String = ""
    @State private var selectedCategory: MemoryCategory? = nil
    @State private var showAddSheet: Bool = false
    @State private var editingMemory: MemoryItem?
    @State private var draftContent: String = ""
    @State private var draftCategory: MemoryCategory = .preferences
    @State private var validationAlert: String?

    public init(memoryManager: MemoryManager, store: PersistenceStore) {
        self.memoryManager = memoryManager
        self.store = store
    }

    private var filteredPersistent: [MemoryItem] {
        memoryManager.searchMemories(query: searchText, category: selectedCategory)
    }

    public var body: some View {
        List {
            Section {
                Toggle("Enable Contextual Memory", isOn: $store.settings.memoryEnabled)
                    .tint(HBTheme.emerald)
                Toggle("Auto-Summarize Long Conversations", isOn: $store.settings.autoSummarizeLongChats)
                    .tint(HBTheme.cyan)
            } header: {
                Text("Memory Controls")
            } footer: {
                Text("HIGH BUDDY only injects memories relevant to your current message, never silently saves sensitive data, and requires your approval before saving persistent memories.")
            }

            if !memoryManager.activeTopics.isEmpty || !memoryManager.lastSuppliedMemories.isEmpty || !memoryManager.sessionSummary.isEmpty {
                Section("Active Context Inspection") {
                    if !memoryManager.sessionSummary.isEmpty {
                        Text(memoryManager.sessionSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if !memoryManager.activeTopics.isEmpty {
                        HStack {
                            Text("Active Topics")
                                .font(.caption.weight(.semibold))
                            Spacer()
                            Text(memoryManager.activeTopics.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(HBTheme.cyan)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    if !memoryManager.lastSuppliedMemories.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Supplied to Last Prompt (\(memoryManager.lastSuppliedMemories.count)):")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(HBTheme.emerald)
                            ForEach(memoryManager.lastSuppliedMemories) { item in
                                Text("• [\(item.layer.rawValue)] \(item.content)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            if !memoryManager.pendingSuggestions.isEmpty {
                Section("Pending Suggestions (Needs Your Approval)") {
                    ForEach(memoryManager.pendingSuggestions) { suggestion in
                        VStack(alignment: .leading, spacing: 8) {
                            Label(suggestion.category.rawValue, systemImage: suggestion.category.sfSymbol)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(HBTheme.cyan)
                            Text(suggestion.content)
                                .font(.subheadline)
                            HStack(spacing: 10) {
                                Button("Save to Memory") {
                                    memoryManager.approveSuggestion(suggestion)
                                    HapticsManager.shared.success()
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(HBTheme.emerald)
                                .controlSize(.small)

                                Button("Dismiss", role: .cancel) {
                                    memoryManager.dismissSuggestion(suggestion)
                                }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            Section {
                if memoryManager.sessionMemories.isEmpty {
                    Text("No active session notes yet. Relevant details from your current hangout appear here automatically and reset when cleared.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(memoryManager.sessionMemories) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Label(item.category.rawValue, systemImage: item.category.sfSymbol)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(HBTheme.violet)
                            Text(item.content)
                                .font(.subheadline)
                        }
                    }
                    Button("Clear Session Memory", role: .destructive) {
                        memoryManager.clearSessionMemories()
                    }
                    .font(.caption.weight(.semibold))
                }
            } header: {
                Text("Layer 2: Session Memory (Ephemeral)")
            }

            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryPill("All", active: selectedCategory == nil) { selectedCategory = nil }
                        ForEach(MemoryCategory.allCases) { cat in
                            categoryPill(cat.rawValue, active: selectedCategory == cat) { selectedCategory = cat }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))

                if filteredPersistent.isEmpty {
                    Text(searchText.isEmpty ? "No saved persistent memories yet. Tap + to add preferences you'd like HIGH BUDDY to remember across sessions." : "No memories match \"\(searchText)\".")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredPersistent) { item in
                        Button {
                            editingMemory = item
                            draftContent = item.content
                            draftCategory = item.category
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Label(item.category.rawValue, systemImage: item.category.sfSymbol)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(HBTheme.emerald)
                                    Spacer()
                                    Text(DateFormatting.relativeDate(item.updatedAt))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Text(item.content)
                                    .font(.subheadline)
                                    .foregroundStyle(HBTheme.primaryText(for: colorScheme))
                            }
                            .padding(.vertical, 3)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                memoryManager.deletePersistentMemory(id: item.id)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text("Layer 3: Persistent Memory (\(memoryManager.persistentMemories.count))")
            }
        }
        .searchable(text: $searchText, prompt: "Search memories...")
        .navigationTitle("Memory Center")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    draftContent = ""
                    draftCategory = .preferences
                    showAddSheet = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
                .accessibilityLabel("Add memory")
            }
        }
        .sheet(isPresented: $showAddSheet) {
            memoryEditorSheet(title: "New Memory") {
                if MemoryManager.containsSensitivePersonalData(draftContent) {
                    validationAlert = "HIGH BUDDY blocks saving passwords, card numbers, SSNs, or other sensitive credentials into companion memory."
                } else if !memoryManager.addPersistentMemory(content: draftContent, category: draftCategory) {
                    validationAlert = "That memory is either empty or already saved."
                } else {
                    showAddSheet = false
                }
            }
        }
        .sheet(item: $editingMemory) { item in
            memoryEditorSheet(title: "Edit Memory") {
                if MemoryManager.containsSensitivePersonalData(draftContent) {
                    validationAlert = "Sensitive personal credentials cannot be saved to companion memory."
                } else {
                    memoryManager.updatePersistentMemory(id: item.id, newContent: draftContent, category: draftCategory)
                    editingMemory = nil
                }
            }
        }
        .alert("Memory Notice", isPresented: Binding(get: { validationAlert != nil }, set: { if !$0 { validationAlert = nil } })) {
            Button("OK") { validationAlert = nil }
        } message: {
            Text(validationAlert ?? "")
        }
    }

    private func categoryPill(_ label: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? .white : HBTheme.primaryText(for: colorScheme))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? HBTheme.violet : HBTheme.elevatedSurface(for: colorScheme)))
        }
        .buttonStyle(.plain)
    }

    private func memoryEditorSheet(title: String, onSave: @escaping () -> Void) -> some View {
        NavigationStack {
            Form {
                Section("Category") {
                    Picker("Category", selection: $draftCategory) {
                        ForEach(MemoryCategory.allCases) { cat in
                            Text(cat.rawValue).tag(cat)
                        }
                    }
                }
                Section("What should HIGH BUDDY remember?") {
                    TextField("e.g., I love sci-fi podcasts and dry humor", text: $draftContent, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        showAddSheet = false
                        editingMemory = nil
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save", action: onSave)
                        .fontWeight(.semibold)
                        .disabled(draftContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
