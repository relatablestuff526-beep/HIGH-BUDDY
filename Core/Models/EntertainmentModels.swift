import Foundation

public enum QuestionCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case strange = "Strange"
    case funnyHypotheticals = "Funny Hypotheticals"
    case philosophical = "Philosophical"
    case imaginative = "Imaginative"
    case science = "Science"
    case personalReflection = "Personal Reflection"

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .strange: return "sparkles"
        case .funnyHypotheticals: return "face.smiling"
        case .philosophical: return "brain.head.profile"
        case .imaginative: return "wand.and.stars"
        case .science: return "atom"
        case .personalReflection: return "heart.text.square"
        }
    }
}

public struct RandomQuestion: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let category: QuestionCategory
    public let prompt: String
    public let followUp: String

    public init(id: String, category: QuestionCategory, prompt: String, followUp: String) {
        self.id = id
        self.category = category
        self.prompt = prompt
        self.followUp = followUp
    }
}

public enum WouldYouRatherCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case absurd = "Absurd"
    case chill = "Chill"
    case sciFi = "Sci-Fi"
    case everyday = "Everyday"
    case wild = "Wild"

    public var id: String { rawValue }
}

public struct WouldYouRatherPrompt: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let category: WouldYouRatherCategory
    public let absurdityLevel: Int // 1...5
    public let optionA: String
    public let optionB: String
    public let buddyReactionA: String
    public let buddyReactionB: String

    public init(
        id: String,
        category: WouldYouRatherCategory,
        absurdityLevel: Int,
        optionA: String,
        optionB: String,
        buddyReactionA: String,
        buddyReactionB: String
    ) {
        self.id = id
        self.category = category
        self.absurdityLevel = absurdityLevel
        self.optionA = optionA
        self.optionB = optionB
        self.buddyReactionA = buddyReactionA
        self.buddyReactionB = buddyReactionB
    }
}

public enum FactCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case space = "Space"
    case animals = "Animals"
    case humanBiology = "Human Biology"
    case physics = "Physics"
    case nature = "Nature"
    case technology = "Technology"
    case history = "History"
    case psychology = "Psychology"

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .space: return "moon.stars.fill"
        case .animals: return "pawprint.fill"
        case .humanBiology: return "figure.stand"
        case .physics: return "waveform.path.ecg"
        case .nature: return "leaf.fill"
        case .technology: return "cpu.fill"
        case .history: return "clock.arrow.circlepath"
        case .psychology: return "brain"
        }
    }
}

public struct WeirdFact: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let category: FactCategory
    public let headline: String
    public let detail: String
    public let discussionHook: String

    public init(id: String, category: FactCategory, headline: String, detail: String, discussionHook: String) {
        self.id = id
        self.category = category
        self.headline = headline
        self.detail = detail
        self.discussionHook = discussionHook
    }
}

public enum StoryGenre: String, CaseIterable, Codable, Identifiable, Sendable {
    case sciFi = "Sci-Fi"
    case fantasy = "Fantasy"
    case mystery = "Mystery"
    case comedy = "Comedy"
    case adventure = "Adventure"

    public var id: String { rawValue }

    public var sfSymbol: String {
        switch self {
        case .sciFi: return "sparkles.tv"
        case .fantasy: return "flame.fill"
        case .mystery: return "magnifyingglass"
        case .comedy: return "theatermasks.fill"
        case .adventure: return "safari.fill"
        }
    }
}

public struct StoryChoice: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let nextNodeID: String

    public init(id: String, label: String, nextNodeID: String) {
        self.id = id
        self.label = label
        self.nextNodeID = nextNodeID
    }
}

public struct StoryNode: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let text: String
    public let choices: [StoryChoice]
    public let endingTitle: String?

    public var isEnding: Bool { choices.isEmpty }

    public init(id: String, text: String, choices: [StoryChoice] = [], endingTitle: String? = nil) {
        self.id = id
        self.text = text
        self.choices = choices
        self.endingTitle = endingTitle
    }
}

public struct InteractiveStory: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let genre: StoryGenre
    public let synopsis: String
    public let startNodeID: String
    public let nodes: [String: StoryNode]

    public init(id: String, title: String, genre: StoryGenre, synopsis: String, startNodeID: String, nodes: [String: StoryNode]) {
        self.id = id
        self.title = title
        self.genre = genre
        self.synopsis = synopsis
        self.startNodeID = startNodeID
        self.nodes = nodes
    }
}

public enum FavoriteContentKind: String, Codable, CaseIterable, Sendable {
    case question
    case wouldYouRather
    case fact
    case thought
    case book
    case wikiArticle
}

public struct FavoriteItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let kind: FavoriteContentKind
    public let title: String
    public let subtitle: String
    public let savedAt: Date

    public init(id: String, kind: FavoriteContentKind, title: String, subtitle: String, savedAt: Date = Date()) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.savedAt = savedAt
    }
}
