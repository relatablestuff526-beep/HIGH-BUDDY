import Foundation

/// Free, keyless Wikipedia REST API client for random discoveries and topic exploration.
public final class WikipediaClient: Sendable {
    private let http: HTTPClient

    public init(http: HTTPClient = HTTPClient()) {
        self.http = http
    }

    public func fetchRandomTopic() async throws -> WikiTopicSummary {
        guard let url = URL(string: "https://en.wikipedia.org/api/rest_v1/page/random/summary") else {
            throw NetworkError.invalidURL
        }
        let dto = try await http.fetchJSON(WikiSummaryDTO.self, url: url)
        return mapDTO(dto)
    }

    public func fetchTopicSummary(title: String) async throws -> WikiTopicSummary {
        let formatted = title.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "_")
        guard !formatted.isEmpty,
              let encoded = formatted.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://en.wikipedia.org/api/rest_v1/page/summary/\(encoded)") else {
            throw NetworkError.invalidURL
        }
        let dto = try await http.fetchJSON(WikiSummaryDTO.self, url: url)
        return mapDTO(dto)
    }

    private func mapDTO(_ dto: WikiSummaryDTO) -> WikiTopicSummary {
        WikiTopicSummary(
            id: dto.pageid.map(String.init) ?? dto.title,
            title: dto.title,
            extract: dto.extract,
            description: dto.description,
            pageURL: dto.contentUrls?.desktop?.page.flatMap(URL.init(string:))
        )
    }

    private struct WikiSummaryDTO: Decodable {
        let pageid: Int?
        let title: String
        let description: String?
        let extract: String
        let contentUrls: ContentURLs?

        enum CodingKeys: String, CodingKey {
            case pageid, title, description, extract
            case contentUrls = "content_urls"
        }

        struct ContentURLs: Decodable {
            let desktop: Desktop?
            struct Desktop: Decodable {
                let page: String?
            }
        }
    }
}
