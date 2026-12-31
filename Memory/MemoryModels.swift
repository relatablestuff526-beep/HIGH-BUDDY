import Foundation

public enum MemoryLayer: String, CaseIterable, Codable, Identifiable, Sendable {
    case shortTerm = "Short-Term"
    case session = "Session"
    case persistent = "Persistent"

    public var id: String { rawValue }
}

public enum MemoryCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case preferences = "Preferences"
    case interests = "Interests"
    case companionStyle = "Companion Style"
    case context = "Life & Context"
    case goals = "Projects & Goals"

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .preferences: return "slider.horizontal.3"
        case .interests: return "sparkles"
        case .companionStyle: return "bubble.left.and.bubble.right.fill"
        case .context: return "bookmark.fill"
        case .goals: return "flag.fill"
        }
    }
}

public struct MemoryItem: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var layer: MemoryLayer
    public var category: MemoryCategory
    public var content: String
    public var keywords: [String]
    public var isUserApproved: Bool
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        layer: MemoryLayer = .persistent,
        category: MemoryCategory = .preferences,
        content: String,
        keywords: [String] = [],
        isUserApproved: Bool = true,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.layer = layer
        self.category = category
        self.content = content
        self.keywords = keywords.isEmpty ? Self.extractKeywords(from: content) : keywords
        self.isUserApproved = isUserApproved
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public static func extractKeywords(from text: String) -> [String] {
        let stopWords: Set<String> = [
            "the", "and", "that", "this", "with", "from", "have", "just", "like", "what",
            "about", "really", "very", "some", "more", "your", "you", "are", "was", "were",
            "user", "prefers", "likes", "wants", "loves", "enjoys"
        ]
        let tokens = text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 && !stopWords.contains($0) }
        return Array(Set(tokens)).sorted()
    }
}
