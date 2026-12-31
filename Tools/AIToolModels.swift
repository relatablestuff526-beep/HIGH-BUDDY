import Foundation

/// Strict allowlist of validated local and optional public tools callable by local LLMs.
/// Any tool name outside this enum is unconditionally rejected before execution.
public enum AIToolName: String, CaseIterable, Codable, Sendable {
    case searchConversations = "search_conversations"
    case retrieveMemories = "retrieve_memories"
    case getAppSettings = "get_app_settings"
    case sessionStatus = "session_status"
    case playMiniGame = "play_mini_game"
    case randomFact = "random_fact"
    case storyStarter = "story_starter"
    case ambientAudioControl = "ambient_audio_control"
    case scheduleReminder = "schedule_reminder"
    case publicLookup = "public_lookup"

    public var isExternalCapable: Bool {
        self == .publicLookup
    }

    public var summaryDescription: String {
        switch self {
        case .searchConversations: return "Search local past conversations by keyword (`query`)."
        case .retrieveMemories: return "Retrieve approved local memories matching `query`."
        case .getAppSettings: return "Inspect active companion name, personality, and AI settings (read-only)."
        case .sessionStatus: return "Inspect current private companion session duration & mood (read-only)."
        case .playMiniGame: return "Fetch an offline trivia, riddle, or word association prompt (`kind`: trivia|riddle|word)."
        case .randomFact: return "Fetch a verified offline weird fact (`category`: space|animals|biology|physics|nature|technology|history|psychology)."
        case .storyStarter: return "Fetch an interactive story starter (`genre`: scifi|fantasy|mystery|comedy|adventure)."
        case .ambientAudioControl: return "Start or stop local ambient soundscape (`action`: play|stop, `sound`: rain|ocean|wind|whitenoise|nature)."
        case .scheduleReminder: return "Schedule a user-authorized local reminder (`title`, `minutes`: 1-180)."
        case .publicLookup: return "Optional keyless public topic lookup when enabled (`service`: wikipedia|books|music, `query`)."
        }
    }
}

public struct AIToolCallRequest: Equatable, Sendable {
    public let name: AIToolName
    public let arguments: [String: String]

    public init(name: AIToolName, arguments: [String: String] = [:]) {
        self.name = name
        self.arguments = arguments
    }
}

public struct AIToolExecutionResult: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let toolName: AIToolName
    public let output: String
    public let isExternalSource: Bool
    public let sourceAttribution: String
    public let succeeded: Bool

    public init(
        id: UUID = UUID(),
        toolName: AIToolName,
        output: String,
        isExternalSource: Bool = false,
        sourceAttribution: String,
        succeeded: Bool = true
    ) {
        self.id = id
        self.toolName = toolName
        self.output = output
        self.isExternalSource = isExternalSource
        self.sourceAttribution = sourceAttribution
        self.succeeded = succeeded
    }
}

/// Strictly parses and validates `<tool_call>{...}</tool_call>` JSON requests emitted by local LLMs.
/// Rejects malformed JSON, unknown tool names, oversized arguments, and control characters.
public enum AIToolCallParser {
    private static let maxArgumentCount = 6
    private static let maxArgumentValueLength = 160

    public static func parseFirstToolCall(from text: String) -> AIToolCallRequest? {
        guard let openRange = text.range(of: "<tool_call>"),
              let closeRange = text.range(of: "</tool_call>", range: openRange.upperBound..<text.endIndex) else {
            return nil
        }

        let jsonSlice = String(text[openRange.upperBound..<closeRange.lowerBound])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = jsonSlice.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawName = object["name"] as? String,
              let validName = AIToolName(rawValue: rawName.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return nil
        }

        var validatedArgs: [String: String] = [:]
        if let rawArgs = object["arguments"] as? [String: Any] {
            for (key, value) in rawArgs.prefix(maxArgumentCount) {
                let cleanKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !cleanKey.isEmpty && cleanKey.count <= 40 else { continue }
                let strVal: String
                if let s = value as? String {
                    strVal = s
                } else if let n = value as? NSNumber {
                    strVal = n.stringValue
                } else {
                    continue
                }
                let sanitized = TextSanitizer.sanitizeUserInput(strVal, maxLength: maxArgumentValueLength)
                validatedArgs[cleanKey] = sanitized
            }
        }

        return AIToolCallRequest(name: validName, arguments: validatedArgs)
    }

    public static func stripToolCallMarkup(from text: String) -> String {
        var result = text
        while let openRange = result.range(of: "<tool_call>") {
            if let closeRange = result.range(of: "</tool_call>", range: openRange.upperBound..<result.endIndex) {
                result.removeSubrange(openRange.lowerBound..<closeRange.upperBound)
            } else {
                result.removeSubrange(openRange.lowerBound..<result.endIndex)
                break
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func toolsPromptAppendix(allowPublicAPIs: Bool) -> String {
        let allowedTools = AIToolName.allCases.filter { allowPublicAPIs || !$0.isExternalCapable }
        let list = allowedTools.map { "- \($0.rawValue): \($0.summaryDescription)" }.joined(separator: "\n")
        return """
        OPTIONAL STRUCTURED TOOLS (use ONLY when the user explicitly asks to search local history/memories, play ambient audio, set a reminder, fetch a local fact/game/story, or look up public info):
        Emit exactly one JSON block: <tool_call>{"name":"tool_name","arguments":{"key":"value"}}</tool_call>
        Available allowlisted tools:
        \(list)
        Never invent tool names. For normal conversation, reply directly without calling a tool.
        """
    }
}
