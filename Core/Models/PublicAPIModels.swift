import Foundation

public struct WeatherSnapshot: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public let locationName: String
    public let temperatureCelsius: Double
    public let apparentTemperatureCelsius: Double
    public let humidityPercent: Int
    public let windSpeedKmh: Double
    public let weatherCode: Int
    public let dailyForecast: [DailyForecastItem]
    public let fetchedAt: Date

    public init(
        id: UUID = UUID(),
        locationName: String,
        temperatureCelsius: Double,
        apparentTemperatureCelsius: Double,
        humidityPercent: Int,
        windSpeedKmh: Double,
        weatherCode: Int,
        dailyForecast: [DailyForecastItem],
        fetchedAt: Date = Date()
    ) {
        self.id = id
        self.locationName = locationName
        self.temperatureCelsius = temperatureCelsius
        self.apparentTemperatureCelsius = apparentTemperatureCelsius
        self.humidityPercent = humidityPercent
        self.windSpeedKmh = windSpeedKmh
        self.weatherCode = weatherCode
        self.dailyForecast = dailyForecast
        self.fetchedAt = fetchedAt
    }

    public var temperatureFahrenheit: Double {
        (temperatureCelsius * 9.0 / 5.0) + 32.0
    }

    public var conditionDescription: String {
        switch weatherCode {
        case 0: return "Clear sky"
        case 1, 2, 3: return "Partly cloudy"
        case 45, 48: return "Foggy"
        case 51, 53, 55: return "Light drizzle"
        case 61, 63, 65: return "Rain"
        case 71, 73, 75: return "Snowfall"
        case 80, 81, 82: return "Rain showers"
        case 95, 96, 99: return "Thunderstorm"
        default: return "Mixed skies"
        }
    }

    public var sfSymbol: String {
        switch weatherCode {
        case 0: return "sun.max.fill"
        case 1, 2, 3: return "cloud.sun.fill"
        case 45, 48: return "cloud.fog.fill"
        case 51...67, 80...82: return "cloud.rain.fill"
        case 71...77: return "snowflake"
        case 95...99: return "cloud.bolt.rain.fill"
        default: return "cloud.fill"
        }
    }
}

public struct DailyForecastItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let dateString: String
    public let minCelsius: Double
    public let maxCelsius: Double
    public let weatherCode: Int

    public init(dateString: String, minCelsius: Double, maxCelsius: Double, weatherCode: Int) {
        self.id = dateString
        self.dateString = dateString
        self.minCelsius = minCelsius
        self.maxCelsius = maxCelsius
        self.weatherCode = weatherCode
    }
}

public struct WikiTopicSummary: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let extract: String
    public let description: String?
    public let pageURL: URL?

    public init(id: String, title: String, extract: String, description: String?, pageURL: URL?) {
        self.id = id
        self.title = title
        self.extract = extract
        self.description = description
        self.pageURL = pageURL
    }
}

public struct BookRecommendation: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let author: String
    public let firstPublishYear: Int?
    public let subjectPreview: String?

    public init(id: String, title: String, author: String, firstPublishYear: Int?, subjectPreview: String?) {
        self.id = id
        self.title = title
        self.author = author
        self.firstPublishYear = firstPublishYear
        self.subjectPreview = subjectPreview
    }
}

public struct MusicTrackDiscovery: Identifiable, Codable, Equatable, Sendable {
    public let id: Int
    public let trackName: String
    public let artistName: String
    public let collectionName: String
    public let genreName: String
    public let trackViewURL: URL?
    public let artworkURL: URL?

    public init(
        id: Int,
        trackName: String,
        artistName: String,
        collectionName: String,
        genreName: String,
        trackViewURL: URL?,
        artworkURL: URL?
    ) {
        self.id = id
        self.trackName = trackName
        self.artistName = artistName
        self.collectionName = collectionName
        self.genreName = genreName
        self.trackViewURL = trackViewURL
        self.artworkURL = artworkURL
    }
}
