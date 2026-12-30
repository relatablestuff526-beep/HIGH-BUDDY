import Foundation

public enum NetworkError: LocalizedError, Equatable, Sendable {
    case invalidURL
    case offline
    case timedOut
    case rateLimited
    case serverError(statusCode: Int)
    case invalidResponse
    case decodingFailed
    case apiDisabledByUser

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not construct a valid lookup address."
        case .offline:
            return "You appear to be offline. Core HIGH BUDDY features continue working without internet."
        case .timedOut:
            return "The public service took too long to respond. Try again in a moment."
        case .rateLimited:
            return "This public API is temporarily rate-limited. Please wait a moment before retrying."
        case .serverError(let code):
            return "The public service returned an error (HTTP \(code))."
        case .invalidResponse:
            return "Received an unexpected response from the public service."
        case .decodingFailed:
            return "The public service returned incomplete or unreadable data."
        case .apiDisabledByUser:
            return "Optional Public API lookups are turned off in Settings -> Privacy."
        }
    }
}
