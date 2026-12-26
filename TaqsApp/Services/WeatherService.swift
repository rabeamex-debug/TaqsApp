import Foundation

enum WeatherServiceError: LocalizedError {
    case invalidURL
    case networkFailure
    case badResponse(statusCode: Int)
    case decodingFailure

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "عنوان خدمة الطقس غير صالح."
        case .networkFailure:
            return "تعذر الاتصال بالإنترنت. تحقق من الشبكة وحاول مجدداً."
        case .badResponse(let statusCode):
            return "خادم الطقس أرجع خطأ (رمز: \(statusCode))."
        case .decodingFailure:
            return "تعذر قراءة بيانات الطقس المستلمة."
        }
    }
}

final class WeatherService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchWeather(for city: SavedCity) async throws -> WeatherSnapshot {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(city.latitude)),
            URLQueryItem(name: "longitude", value: String(city.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,surface_pressure,wind_speed_10m,wind_direction_10m"),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code,precipitation_probability,is_day,visibility,uv_index"),
            URLQueryItem(name: "daily", value: "weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]

        guard let url = components?.url else {
            throw WeatherServiceError.invalidURL
        }

        let data = try await performGET(url: url)

        let decoded: OpenMeteoForecastResponse
        do {
            decoded = try JSONDecoder().decode(OpenMeteoForecastResponse.self, from: data)
        } catch {
            throw WeatherServiceError.decodingFailure
        }

        let tzIdentifier = decoded.timezone ?? TimeZone.current.identifier
        let cityTimeZone = TimeZone(identifier: tzIdentifier) ?? TimeZone.current

        let isoDateTimeFormatter = DateFormatter()
        isoDateTimeFormatter.locale = Locale(identifier: "en_US_POSIX")
        isoDateTimeFormatter.timeZone = cityTimeZone
        isoDateTimeFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm"

        let isoDateFormatter = DateFormatter()
        isoDateFormatter.locale = Locale(identifier: "en_US_POSIX")
        isoDateFormatter.timeZone = cityTimeZone
        isoDateFormatter.dateFormat = "yyyy-MM-dd"

        let currentDate = isoDateTimeFormatter.date(from: decoded.current.time) ?? Date()

        var hourlyPoints: [HourlyPoint] = []
        var matchedHourIndex = 0
        var smallestDiff = TimeInterval.greatestFiniteMagnitude

        let hourlyCount = min(
            decoded.hourly.time.count,
            decoded.hourly.temperature_2m.count,
            decoded.hourly.weather_code.count
        )

        for idx in 0..<hourlyCount {
            guard let date = isoDateTimeFormatter.date(from: decoded.hourly.time[idx]) else {
                continue
            }

            let diff = abs(date.timeIntervalSince(currentDate))
            if diff < smallestDiff {
                smallestDiff = diff
                matchedHourIndex = idx
            }

            if date >= currentDate.addingTimeInterval(-3500) && hourlyPoints.count < 24 {
                let rainProb = safeElement(decoded.hourly.precipitation_probability, at: idx) ?? 0
                let isDayFlag = safeElement(decoded.hourly.is_day, at: idx) ?? decoded.current.is_day
                hourlyPoints.append(
                    HourlyPoint(
                        id: date,
                        time: date,
                        temperature: decoded.hourly.temperature_2m[idx],
                        wmoCode: decoded.hourly.weather_code[idx],
                        precipitationProbability: rainProb,
                        isDay: isDayFlag == 1
                    )
                )
            }
        }

        let currentVisibilityMeters = safeElement(decoded.hourly.visibility, at: matchedHourIndex) ?? 10000
        let currentUV = safeElement(decoded.hourly.uv_index, at: matchedHourIndex) ?? 0

        var dailyPoints: [DailyPoint] = []
        let dailyCount = min(
            decoded.daily.time.count,
            decoded.daily.weather_code.count,
            decoded.daily.temperature_2m_max.count,
            decoded.daily.temperature_2m_min.count
        )

        for idx in 0..<dailyCount {
            guard let date = isoDateFormatter.date(from: decoded.daily.time[idx]) else {
                continue
            }
            let rainProb = safeElement(decoded.daily.precipitation_probability_max, at: idx) ?? 0
            let uvMax = safeElement(decoded.daily.uv_index_max, at: idx) ?? 0
            dailyPoints.append(
                DailyPoint(
                    id: date,
                    date: date,
                    wmoCode: decoded.daily.weather_code[idx],
                    maxTemp: decoded.daily.temperature_2m_max[idx],
                    minTemp: decoded.daily.temperature_2m_min[idx],
                    precipitationProbability: rainProb,
                    uvMax: uvMax
                )
            )
        }

        let sunriseDate = decoded.daily.sunrise?.first.flatMap { isoDateTimeFormatter.date(from: $0) }
        let sunsetDate = decoded.daily.sunset?.first.flatMap { isoDateTimeFormatter.date(from: $0) }

        return WeatherSnapshot(
            city: city,
            fetchedAt: Date(),
            currentTemp: decoded.current.temperature_2m,
            apparentTemp: decoded.current.apparent_temperature,
            humidity: Int(decoded.current.relative_humidity_2m.rounded()),
            windSpeedKmh: decoded.current.wind_speed_10m,
            windDirectionDegrees: decoded.current.wind_direction_10m,
            pressureHpa: decoded.current.surface_pressure,
            visibilityKm: max(0, currentVisibilityMeters / 1000.0),
            uvIndex: max(0, currentUV),
            precipitationMm: max(0, decoded.current.precipitation),
            isDay: decoded.current.is_day == 1,
            wmoCode: decoded.current.weather_code,
            sunrise: sunriseDate,
            sunset: sunsetDate,
            todayHigh: dailyPoints.first?.maxTemp ?? decoded.current.temperature_2m,
            todayLow: dailyPoints.first?.minTemp ?? decoded.current.temperature_2m,
            timezoneIdentifier: tzIdentifier,
            hourly: hourlyPoints,
            daily: dailyPoints
        )
    }

    func searchCities(query: String) async throws -> [SavedCity] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: trimmed),
            URLQueryItem(name: "count", value: "12"),
            URLQueryItem(name: "language", value: "ar"),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components?.url else {
            throw WeatherServiceError.invalidURL
        }

        let data = try await performGET(url: url)

        let decoded: OpenMeteoGeocodingResponse
        do {
            decoded = try JSONDecoder().decode(OpenMeteoGeocodingResponse.self, from: data)
        } catch {
            throw WeatherServiceError.decodingFailure
        }

        return (decoded.results ?? []).map { item in
            SavedCity(
                id: "geo_\(item.id)",
                name: item.name,
                region: item.admin1 ?? "",
                country: item.country ?? "",
                latitude: item.latitude,
                longitude: item.longitude
            )
        }
    }

    private func performGET(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw WeatherServiceError.networkFailure
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw WeatherServiceError.badResponse(statusCode: http.statusCode)
        }

        return data
    }

    private func safeElement<T>(_ array: [T?]?, at index: Int) -> T? {
        guard let array = array, index >= 0, index < array.count else { return nil }
        return array[index]
    }
}
