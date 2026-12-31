import Foundation
import SwiftData

/// 3-Layer Memory Manager:
/// 1. Short-Term: active sliding conversation window (handled with AIContextManager)
/// 2. Session Memory: ephemeral notes & facts for the current hangout session
/// 3. Persistent Memory: user-approved preferences & facts stored locally in SwiftData
///
/// Privacy rules:
/// - Never silently saves sensitive personal info (passwords, SSNs, card numbers, addresses)
/// - Never treats an AI guess as a confirmed user fact (candidates require explicit user approval)
/// - Relevance-based retrieval prevents dumping every memory into every prompt
@MainActor
public final class MemoryManager: ObservableObject {
    @Published public private(set) var persistentMemories: [MemoryItem] = []
    @Published public private(set) var sessionMemories: [MemoryItem] = []
    @Published public private(set) var pendingSuggestions: [MemoryItem] = []
    @Published public private(set) var activeTopics: [String] = []
    @Published public private(set) var lastSuppliedMemories: [MemoryItem] = []
    @Published public private(set) var sessionSummary: String = ""

    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    public init(container: ModelContainer) {
        self.container = container
        refreshPersistentMemories()
    }

    public func refreshPersistentMemories() {
        let descriptor = FetchDescriptor<MemoryItemEntity>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        let entities = (try? context.fetch(descriptor)) ?? []
        persistentMemories = entities.map { $0.toDomain() }
    }

    // MARK: - Sensitive Info Guard

    public static func containsSensitivePersonalData(_ text: String) -> Bool {
        let lower = text.lowercased()
        let sensitiveTerms = [
            "password", "passcode", "pin code", "social security", "ssn", "credit card",
            "cvv", "bank account", "routing number", "passport number", "driver's license",
            "medical record", "prescription number", "secret key", "api key"
        ]
        if sensitiveTerms.contains(where: { lower.contains($0) }) {
            return true
        }
        // Detect 9-digit SSN pattern or 13-19 digit card numbers
        let digitRuns = text.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }
        if digitRuns.contains(where: { $0.count >= 12 }) {
            return true
        }
        if text.range(of: #"\b\d{3}-\d{2}-\d{4}\b"#, options: .regularExpression) != nil {
            return true
        }
        return false
    }

    // MARK: - Duplicate Detection

    public func isDuplicate(_ content: String, in items: [MemoryItem]) -> Bool {
        let normalized = content.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return true }
        let newKeywords = Set(MemoryItem.extractKeywords(from: normalized))
        for existing in items {
            let existingNorm = existing.content.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if existingNorm == normalized { return true }
            if !newKeywords.isEmpty {
                let existingKeys = Set(existing.keywords)
                let overlap = newKeywords.intersection(existingKeys).count
                let unionCount = max(1, newKeywords.union(existingKeys).count)
                if Double(overlap) / Double(unionCount) >= 0.78 {
                    return true
                }
            }
        }
        return false
    }

    // MARK: - Persistent Memory CRUD (Explicit User Approved)

    @discardableResult
    public func addPersistentMemory(content: String, category: MemoryCategory) -> Bool {
        let cleaned = TextSanitizer.sanitizeUserInput(content, maxLength: 280)
        guard !cleaned.isEmpty else { return false }
        guard !Self.containsSensitivePersonalData(cleaned) else { return false }
        guard !isDuplicate(cleaned, in: persistentMemories) else { return false }

        let item = MemoryItem(layer: .persistent, category: category, content: cleaned, isUserApproved: true)
        let entity = MemoryItemEntity(from: item)
        context.insert(entity)
        try? context.save()
        refreshPersistentMemories()
        return true
    }

    public func updatePersistentMemory(id: UUID, newContent: String, category: MemoryCategory) {
        let cleaned = TextSanitizer.sanitizeUserInput(newContent, maxLength: 280)
        guard !cleaned.isEmpty, !Self.containsSensitivePersonalData(cleaned) else { return }
        let predicate = #Predicate<MemoryItemEntity> { $0.id == id }
        var descriptor = FetchDescriptor<MemoryItemEntity>(predicate: predicate)
        descriptor.fetchLimit = 1
        guard let entity = (try? context.fetch(descriptor))?.first else { return }
        entity.content = cleaned
        entity.categoryRaw = category.rawValue
        entity.keywordsJoined = MemoryItem.extractKeywords(from: cleaned).joined(separator: ",")
        entity.updatedAt = Date()
        try? context.save()
        refreshPersistentMemories()
    }

    public func deletePersistentMemory(id: UUID) {
        let predicate = #Predicate<MemoryItemEntity> { $0.id == id }
        if let matches = try? context.fetch(FetchDescriptor<MemoryItemEntity>(predicate: predicate)) {
            matches.forEach { context.delete($0) }
            try? context.save()
            refreshPersistentMemories()
        }
    }

    public func deleteAllPersistentMemories() {
        let all = (try? context.fetch(FetchDescriptor<MemoryItemEntity>())) ?? []
        all.forEach { context.delete($0) }
        try? context.save()
        refreshPersistentMemories()
    }

    // MARK: - Session Memory & Approval Workflow

    public func addSessionMemory(content: String, category: MemoryCategory = .context) {
        let cleaned = TextSanitizer.sanitizeUserInput(content, maxLength: 240)
        guard !cleaned.isEmpty, !Self.containsSensitivePersonalData(cleaned) else { return }
        guard !isDuplicate(cleaned, in: sessionMemories) else { return }
        let item = MemoryItem(layer: .session, category: category, content: cleaned, isUserApproved: true)
        sessionMemories.insert(item, at: 0)
        if sessionMemories.count > 12 {
            sessionMemories = Array(sessionMemories.prefix(12))
        }
    }

    public func clearSessionMemories() {
        sessionMemories.removeAll()
    }

    /// Detects explicit user preference statements (e.g. "I love jazz", "call me Sam", "my favorite...")
    /// and queues them as pending suggestions for explicit user approval — never silently saved to persistent memory.
    public func extractMemorySuggestionIfAppropriate(from userMessage: String) {
        let cleaned = TextSanitizer.sanitizeUserInput(userMessage, maxLength: 240)
        guard cleaned.count >= 8, !Self.containsSensitivePersonalData(cleaned) else { return }
        let lower = cleaned.lowercased()

        let category: MemoryCategory? = {
            if lower.contains("i love ") || lower.contains("my favorite ") || lower.contains("i'm into ") || lower.contains("i really enjoy ") {
                return .interests
            }
            if lower.contains("i prefer ") || lower.contains("call me ") || lower.contains("please keep ") {
                return .preferences
            }
            if lower.contains("i'm working on ") || lower.contains("my goal is ") || lower.contains("i'm building ") {
                return .goals
            }
            return nil
        }()

        guard let category else { return }
        // Record in ephemeral session memory immediately for current conversation continuity
        addSessionMemory(content: cleaned, category: category)

        // Queue as an unapproved suggestion for optional persistent saving
        guard !isDuplicate(cleaned, in: persistentMemories),
              !isDuplicate(cleaned, in: pendingSuggestions) else { return }
        pendingSuggestions.insert(
            MemoryItem(layer: .persistent, category: category, content: cleaned, isUserApproved: false),
            at: 0
        )
        if pendingSuggestions.count > 5 {
            pendingSuggestions = Array(pendingSuggestions.prefix(5))
        }
    }

    public func approveSuggestion(_ item: MemoryItem) {
        pendingSuggestions.removeAll { $0.id == item.id }
        _ = addPersistentMemory(content: item.content, category: item.category)
    }

    public func dismissSuggestion(_ item: MemoryItem) {
        pendingSuggestions.removeAll { $0.id == item.id }
    }

    // MARK: - Search & Relevance-Based Retrieval

    public func searchMemories(query: String, category: MemoryCategory? = nil) -> [MemoryItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return persistentMemories.filter { item in
            let catOK = category == nil || item.category == category
            let queryOK = trimmed.isEmpty ||
                item.content.lowercased().contains(trimmed) ||
                item.keywords.contains(where: { $0.contains(trimmed) })
            return catOK && queryOK
        }
    }

    /// Retrieves only the top-K relevant memories for the current user prompt instead of dumping all saved memories.
    public func retrieveRelevantMemories(for query: String, maxPersistent: Int = 3, maxSession: Int = 3) -> [MemoryItem] {
        let queryKeywords = Set(MemoryItem.extractKeywords(from: query))

        func score(_ item: MemoryItem) -> Double {
            let itemKeywords = Set(item.keywords)
            let overlap = Double(queryKeywords.intersection(itemKeywords).count)
            // Companion style preferences always have a subtle baseline relevance
            let styleBoost = item.category == .companionStyle ? 0.6 : 0.0
            return overlap * 2.0 + styleBoost
        }

        let rankedPersistent = persistentMemories
            .filter { $0.isUserApproved }
            .map { ($0, score($0)) }
            .filter { $0.1 > 0.0 }
            .sorted { lhs, rhs in
                if lhs.1 != rhs.1 { return lhs.1 > rhs.1 }
                return lhs.0.updatedAt > rhs.0.updatedAt
            }
            .prefix(maxPersistent)
            .map(\.0)

        let rankedSession = sessionMemories
            .map { ($0, score($0) + 0.5) }
            .sorted { $0.1 > $1.1 }
            .prefix(maxSession)
            .map(\.0)

        let combined = Array(rankedPersistent) + Array(rankedSession)
        lastSuppliedMemories = combined
        return combined
    }

    public func updateActiveTopics(from messages: [ChatMessage]) {
        let recentUser = messages.filter { $0.role == .user }.suffix(6)
        var counts: [String: Int] = [:]
        for msg in recentUser {
            for kw in MemoryItem.extractKeywords(from: msg.content) {
                counts[kw, default: 0] += 1
            }
        }
        activeTopics = counts
            .sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return lhs.key < rhs.key
            }
            .prefix(6)
            .map(\.key)

        if !recentUser.isEmpty {
            let topicLine = activeTopics.isEmpty ? "general chat" : activeTopics.prefix(4).joined(separator: ", ")
            let noteCount = sessionMemories.count
            sessionSummary = "Active topics: \(topicLine). \(recentUser.count) recent user turns, \(noteCount) session note\(noteCount == 1 ? "" : "s")."
        } else {
            sessionSummary = ""
        }
    }
}
