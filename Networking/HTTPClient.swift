import Foundation

public protocol URLSessionDataFetching: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: URLSessionDataFetching {}

/// Resilient, privacy-respecting HTTP client for optional public keyless APIs.
public final class HTTPClient: Sendable {
    private let session: any URLSessionDataFetching
    private let timeout: TimeInterval

    public init(session: any URLSessionDataFetching = URLSession.shared, timeout: TimeInterval = 12) {
        self.session = session
        self.timeout = timeout
    }

    public func fetchData(url: URL, headers: [String: String] = [:]) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: timeout)
        request.setValue("HighBuddy-iOS/1.0 (LocalFirstCompanion)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw NetworkError.invalidResponse
            }
            switch http.statusCode {
            case 200...299:
                return data
            case 429:
                throw NetworkError.rateLimited
            default:
                throw NetworkError.serverError(statusCode: http.statusCode)
            }
        } catch let netError as NetworkError {
            throw netError
        } catch let urlError as URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                throw NetworkError.offline
            case .timedOut:
                throw NetworkError.timedOut
            default:
                throw NetworkError.invalidResponse
            }
        } catch {
            throw NetworkError.invalidResponse
        }
    }

    public func fetchJSON<T: Decodable>(_ type: T.Type, url: URL, headers: [String: String] = [:]) async throws -> T {
        let data = try await fetchData(url: url, headers: headers)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingFailed
        }
    }
}
