import Foundation

/// Free, keyless Open-Meteo geocoding & forecast client.
public final class OpenMeteoClient: Sendable {
    private let http: HTTPClient

    public init(http: HTTPClient = HTTPClient()) {
        self.http = http
    }

    public func fetchWeather(forCity city: String) async throws -> WeatherSnapshot {
        let trimmed = city.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let encodedCity = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let geoURL = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(encodedCity)&count=1&language=en&format=json") else {
            throw NetworkError.invalidURL
        }

        let geoResponse = try await http.fetchJSON(GeocodingResponse.self, url: geoURL)
        guard let place = geoResponse.results?.first else {
            throw NetworkError.decodingFailed
        }

        let forecastURLString = "https://api.open-meteo.com/v1/forecast?latitude=\(place.latitude)&longitude=\(place.longitude)&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,wind_speed_10m&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=4"
        guard let forecastURL = URL(string: forecastURLString) else {
            throw NetworkError.invalidURL
        }

        let forecast = try await http.fetchJSON(ForecastResponse.self, url: forecastURL)
        let dailyCount = min(
            forecast.daily.time.count,
            forecast.daily.temperature2mMin.count,
            forecast.daily.temperature2mMax.count,
            forecast.daily.weatherCode.count
        )
        let items: [DailyForecastItem] = (0..<dailyCount).map { idx in
            DailyForecastItem(
                dateString: forecast.daily.time[idx],
                minCelsius: forecast.daily.temperature2mMin[idx],
                maxCelsius: forecast.daily.temperature2mMax[idx],
                weatherCode: forecast.daily.weatherCode[idx]
            )
        }

        let displayName = [place.name, place.country].compactMap { $0 }.joined(separator: ", ")
        return WeatherSnapshot(
            locationName: displayName,
            temperatureCelsius: forecast.current.temperature2m,
            apparentTemperatureCelsius: forecast.current.apparentTemperature,
            humidityPercent: forecast.current.relativeHumidity2m,
            windSpeedKmh: forecast.current.windSpeed10m,
            weatherCode: forecast.current.weatherCode,
            dailyForecast: items
        )
    }

    private struct GeocodingResponse: Decodable {
        let results: [Place]?
        struct Place: Decodable {
            let name: String
            let country: String?
            let latitude: Double
            let longitude: Double
        }
    }

    private struct ForecastResponse: Decodable {
        let current: Current
        let daily: Daily

        struct Current: Decodable {
            let temperature2m: Double
            let apparentTemperature: Double
            let relativeHumidity2m: Int
            let weatherCode: Int
            let windSpeed10m: Double

            enum CodingKeys: String, CodingKey {
                case temperature2m = "temperature_2m"
                case apparentTemperature = "apparent_temperature"
                case relativeHumidity2m = "relative_humidity_2m"
                case weatherCode = "weather_code"
                case windSpeed10m = "wind_speed_10m"
            }
        }

        struct Daily: Decodable {
            let time: [String]
            let weatherCode: [Int]
            let temperature2mMax: [Double]
            let temperature2mMin: [Double]

            enum CodingKeys: String, CodingKey {
                case time
                case weatherCode = "weather_code"
                case temperature2mMax = "temperature_2m_max"
                case temperature2mMin = "temperature_2m_min"
            }
        }
    }
}
