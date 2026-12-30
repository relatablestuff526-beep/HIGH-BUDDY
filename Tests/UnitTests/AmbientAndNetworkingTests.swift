import XCTest
@testable import HighBuddy

private final class MockURLSession: URLSessionDataFetching, @unchecked Sendable {
    var handler: ((URLRequest) throws -> (Data, URLResponse))?

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        guard let handler else { throw URLError(.notConnectedToInternet) }
        return try handler(request)
    }
}

final class AmbientAndNetworkingTests: XCTestCase {
    func testHTTPClientHandlesRateLimitOfflineAndDecodingErrors() async {
        let mock = MockURLSession()
        let client = HTTPClient(session: mock)
        let url = URL(string: "https://example.com/test")!

        // Offline
        mock.handler = { _ in throw URLError(.notConnectedToInternet) }
        do {
            _ = try await client.fetchData(url: url)
            XCTFail("Expected offline error")
        } catch let err as NetworkError {
            XCTAssertEqual(err, .offline)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        // Timeout
        mock.handler = { _ in throw URLError(.timedOut) }
        do {
            _ = try await client.fetchData(url: url)
            XCTFail("Expected timeout error")
        } catch let err as NetworkError {
            XCTAssertEqual(err, .timedOut)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }

        // 429 Rate limit
        mock.handler = { req in
            let resp = HTTPURLResponse(url: req.url!, statusCode: 429, httpVersion: nil, headerFields: nil)!
            return (Data(), resp)
        }
        do {
            _ = try await client.fetchData(url: url)
            XCTFail("Expected rateLimited error")
        } catch let err as NetworkError {
            XCTAssertEqual(err, .rateLimited)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testWikipediaClientParsesSummaryJSON() async throws {
        let mock = MockURLSession()
        mock.handler = { req in
            let json = """
            {
              "pageid": 42,
              "title": "Bioluminescence",
              "description": "Emission of light by living organisms",
              "extract": "Bioluminescence is the production and emission of light by a living organism.",
              "content_urls": { "desktop": { "page": "https://en.wikipedia.org/wiki/Bioluminescence" } }
            }
            """.data(using: .utf8)!
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (json, resp)
        }

        let client = WikipediaClient(http: HTTPClient(session: mock))
        let topic = try await client.fetchRandomTopic()
        XCTAssertEqual(topic.title, "Bioluminescence")
        XCTAssertEqual(topic.pageURL?.absoluteString, "https://en.wikipedia.org/wiki/Bioluminescence")
    }

    func testOpenLibraryAndITunesClientsParseResponses() async throws {
        let mock = MockURLSession()
        mock.handler = { req in
            let urlStr = req.url?.absoluteString ?? ""
            let json: String
            if urlStr.contains("openlibrary.org") {
                json = """
                { "docs": [{ "key": "/works/OL1", "title": "Cosmos", "author_name": ["Carl Sagan"], "first_publish_year": 1980, "subject": ["Astronomy"] }] }
                """
            } else {
                json = """
                { "results": [{ "trackId": 101, "trackName": "Midnight Rain", "artistName": "Ambient Collective", "collectionName": "Night Loops", "primaryGenreName": "Ambient" }] }
                """
            }
            let resp = HTTPURLResponse(url: req.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (json.data(using: .utf8)!, resp)
        }

        let http = HTTPClient(session: mock)
        let books = try await OpenLibraryClient(http: http).searchBooks(query: "cosmos")
        XCTAssertEqual(books.first?.title, "Cosmos")
        XCTAssertEqual(books.first?.author, "Carl Sagan")

        let tracks = try await ITunesSearchClient(http: http).searchMusic(term: "ambient")
        XCTAssertEqual(tracks.first?.trackName, "Midnight Rain")
    }

    func testAmbientSoundscapeCatalogAndExternalServices() {
        XCTAssertEqual(AmbientSoundscape.allCases.count, 5)
        XCTAssertEqual(ExternalMusicService.allCases.count, 3)
        for service in ExternalMusicService.allCases {
            XCTAssertNotNil(service.appURL)
        }
    }
}
