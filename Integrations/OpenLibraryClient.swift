import Foundation

/// Free, keyless Open Library search client for book discovery and reading ideas.
public final class OpenLibraryClient: Sendable {
    private let http: HTTPClient

    public init(http: HTTPClient = HTTPClient()) {
        self.http = http
    }

    public func searchBooks(query: String, limit: Int = 8) async throws -> [BookRecommendation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://openlibrary.org/search.json?q=\(encoded)&limit=\(limit)") else {
            throw NetworkError.invalidURL
        }

        let response = try await http.fetchJSON(SearchResponse.self, url: url)
        return response.docs.prefix(limit).map { doc in
            BookRecommendation(
                id: doc.key,
                title: doc.title,
                author: doc.authorName?.first ?? "Unknown Author",
                firstPublishYear: doc.firstPublishYear,
                subjectPreview: doc.subject?.prefix(3).joined(separator: " • ")
            )
        }
    }

    private struct SearchResponse: Decodable {
        let docs: [Doc]
        struct Doc: Decodable {
            let key: String
            let title: String
            let authorName: [String]?
            let firstPublishYear: Int?
            let subject: [String]?

            enum CodingKeys: String, CodingKey {
                case key, title, subject
                case authorName = "author_name"
                case firstPublishYear = "first_publish_year"
            }
        }
    }
}
