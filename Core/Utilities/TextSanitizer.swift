import Foundation

public enum TextSanitizer {
    /// Trims excessive whitespace, removes null/control characters, and caps extreme lengths.
    public static func sanitizeUserInput(_ raw: String, maxLength: Int = 2000) -> String {
        let filtered = raw.unicodeScalars.filter { scalar in
            if scalar == "\n" || scalar == "\t" { return true }
            return !CharacterSet.controlCharacters.contains(scalar)
        }
        let cleaned = String(String.UnicodeScalarView(filtered))
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.count <= maxLength {
            return cleaned
        }
        return String(cleaned.prefix(maxLength))
    }

    /// Generates a clean short conversation title from the first user message.
    public static func deriveThreadTitle(from message: String) -> String {
        let cleaned = sanitizeUserInput(message, maxLength: 60)
            .replacingOccurrences(of: "\n", with: " ")
        guard !cleaned.isEmpty else { return "New Hangout" }
        let words = cleaned.split(separator: " ").prefix(6).joined(separator: " ")
        return words.count < cleaned.count ? "\(words)..." : words
    }
}
