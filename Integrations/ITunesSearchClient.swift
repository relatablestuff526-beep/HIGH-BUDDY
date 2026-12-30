import Foundation

/// Free, keyless Apple iTunes Search API client for music & media discovery.
public final class ITunesSearchClient: Sendable {
    private let http: HTTPClient

    public init(http: HTTPClient = HTTPClient()) {
        self.http = http
    }

    public func searchMusic(term: String, limit: Int = 8) async throws -> [MusicTrackDiscovery] {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://itunes.apple.com/search?term=\(encoded)&media=music&entity=song&limit=\(limit)") else {
            throw NetworkError.invalidURL
        }

        let response = try await http.fetchJSON(ITunesResponse.self, url: url)
        return response.results.compactMap { item in
            guard let id = item.trackId, let name = item.trackName else { return nil }
            return MusicTrackDiscovery(
                id: id,
                trackName: name,
                artistName: item.artistName ?? "Unknown Artist",
                collectionName: item.collectionName ?? "Single",
                genreName: item.primaryGenreName ?? "Music",
                trackViewURL: item.trackViewUrl.flatMap(URL.init(string:)),
                artworkURL: item.artworkUrl100.flatMap(URL.init(string:))
            )
        }
    }

    private struct ITunesResponse: Decodable {
        let results: [TrackDTO]
        struct TrackDTO: Decodable {
            let trackId: Int?
            let trackName: String?
            let artistName: String?
            let collectionName: String?
            let primaryGenreName: String?
            let trackViewUrl: String?
            let artworkUrl100: String?
        }
    }
}
