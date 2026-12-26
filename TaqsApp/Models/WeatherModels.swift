import Foundation
import SwiftUI

// MARK: - Temperature Unit

enum TemperatureUnit: String, Codable, CaseIterable, Identifiable {
    case celsius
    case fahrenheit

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .celsius: return "°م"
        case .fahrenheit: return "°ف"
        }
    }

    var shortLabel: String {
        switch self {
        case .celsius: return "°C"
        case .fahrenheit: return "°F"
        }
    }

    func convert(_ celsiusValue: Double) -> Double {
        switch self {
        case .celsius: return celsiusValue
        case .fahrenheit: return (celsiusValue * 9.0 / 5.0) + 32.0
        }
    }

    func format(_ celsiusValue: Double, showUnit: Bool = false) -> String {
        let rounded = Int(convert(celsiusValue).rounded())
        return showUnit ? "\(rounded)\(shortLabel)" : "\(rounded)°"
    }
}

// MARK: - City Model

struct SavedCity: Identifiable, Codable, Equatable, Hashable {
    let id: String
    let name: String
    let region: String
    let country: String
    let latitude: Double
    let longitude: Double
    let isCurrentLocation: Bool

    init(
        id: String? = nil,
        name: String,
        region: String = "",
        country: String = "",
        latitude: Double,
        longitude: Double,
        isCurrentLocation: Bool = false
    ) {
        self.id = id ?? String(format: "%.3f_%.3f", latitude, longitude)
        self.name = name
        self.region = region
        self.country = country
        self.latitude = latitude
        self.longitude = longitude
        self.isCurrentLocation = isCurrentLocation
    }

    var subtitle: String {
        let parts = [region, country]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0 != name }
        return parts.joined(separator: "، ")
    }

    static let defaultCity = SavedCity(
        id: "default_tripoli",
        name: "طرابلس",
        region: "طرابلس",
        country: "ليبيا",
        latitude: 32.8872,
        longitude: 13.1913
    )

    static let suggestedCities: [SavedCity] = [
        .defaultCity,
        SavedCity(id: "sug_benghazi", name: "بنغازي", region: "بنغازي", country: "ليبيا", latitude: 32.1194, longitude: 20.0868),
        SavedCity(id: "sug_misrata", name: "مصراتة", region: "مصراتة", country: "ليبيا", latitude: 32.3754, longitude: 15.0925),
        SavedCity(id: "sug_sebha", name: "سبها", region: "سبها", country: "ليبيا", latitude: 27.0377, longitude: 14.4283),
        SavedCity(id: "sug_cairo", name: "القاهرة", region: "القاهرة", country: "مصر", latitude: 30.0444, longitude: 31.2357),
        SavedCity(id: "sug_riyadh", name: "الرياض", region: "الرياض", country: "السعودية", latitude: 24.7136, longitude: 46.6753),
        SavedCity(id: "sug_dubai", name: "دبي", region: "دبي", country: "الإمارات", latitude: 25.2048, longitude: 55.2708),
        SavedCity(id: "sug_tunis", name: "تونس", region: "تونس", country: "تونس", latitude: 36.8065, longitude: 10.1815)
    ]
}

// MARK: - WMO Weather Condition Mapping

enum WeatherCondition {
    case clear
    case mainlyClear
    case partlyCloudy
    case overcast
    case fog
    case drizzle
    case rain
    case heavyRain
    case snow
    case thunderstorm

    init(wmoCode: Int) {
        switch wmoCode {
        case 0:
            self = .clear
        case 1:
            self = .mainlyClear
        case 2:
            self = .partlyCloudy
        case 3:
            self = .overcast
        case 45, 48:
            self = .fog
        case 51, 53, 55, 56, 57:
            self = .drizzle
        case 61, 63, 66, 80, 81:
            self = .rain
        case 65, 67, 82:
            self = .heavyRain
        case 71, 73, 75, 77, 85, 86:
            self = .snow
        case 95, 96, 99:
            self = .thunderstorm
        default:
            self = .partlyCloudy
        }
    }

    func arabicDescription(isDay: Bool) -> String {
        switch self {
        case .clear: return isDay ? "صحو ومشمس" : "سماء صافية"
        case .mainlyClear: return isDay ? "صحو غالباً" : "صافٍ غالباً"
        case .partlyCloudy: return "غائم جزئياً"
        case .overcast: return "غائم كلياً"
        case .fog: return "ضبابي"
        case .drizzle: return "رذاذ خفيف"
        case .rain: return "ممطر"
        case .heavyRain: return "أمطار غزيرة"
        case .snow: return "مثلج"
        case .thunderstorm: return "عاصفة رعدية"
        }
    }

    func sfSymbol(isDay: Bool) -> String {
        switch self {
        case .clear:
            return isDay ? "sun.max.fill" : "moon.stars.fill"
        case .mainlyClear, .partlyCloudy:
            return isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case .overcast:
            return "cloud.fill"
        case .fog:
            return "cloud.fog.fill"
        case .drizzle:
            return "cloud.drizzle.fill"
        case .rain:
            return "cloud.rain.fill"
        case .heavyRain:
            return "cloud.heavyrain.fill"
        case .snow:
            return "cloud.snow.fill"
        case .thunderstorm:
            return "cloud.bolt.rain.fill"
        }
    }

    func backgroundColors(isDay: Bool) -> [Color] {
        if !isDay {
            switch self {
            case .thunderstorm, .heavyRain, .rain:
                return [
                    Color(red: 0.05, green: 0.07, blue: 0.14),
                    Color(red: 0.09, green: 0.13, blue: 0.24),
                    Color(red: 0.14, green: 0.19, blue: 0.31)
                ]
            case .overcast, .fog:
                return [
                    Color(red: 0.08, green: 0.10, blue: 0.16),
                    Color(red: 0.14, green: 0.17, blue: 0.25),
                    Color(red: 0.20, green: 0.23, blue: 0.31)
                ]
            default:
                return [
                    Color(red: 0.04, green: 0.06, blue: 0.18),
                    Color(red: 0.08, green: 0.13, blue: 0.32),
                    Color(red: 0.14, green: 0.20, blue: 0.42)
                ]
            }
        }

        switch self {
        case .clear, .mainlyClear:
            return [
                Color(red: 0.09, green: 0.40, blue: 0.78),
                Color(red: 0.18, green: 0.56, blue: 0.90),
                Color(red: 0.36, green: 0.71, blue: 0.95)
            ]
        case .partlyCloudy:
            return [
                Color(red: 0.17, green: 0.38, blue: 0.65),
                Color(red: 0.29, green: 0.52, blue: 0.77),
                Color(red: 0.45, green: 0.63, blue: 0.80)
            ]
        case .overcast, .fog:
            return [
                Color(red: 0.25, green: 0.31, blue: 0.40),
                Color(red: 0.36, green: 0.43, blue: 0.52),
                Color(red: 0.47, green: 0.53, blue: 0.60)
            ]
        case .drizzle, .rain, .heavyRain:
            return [
                Color(red: 0.12, green: 0.21, blue: 0.36),
                Color(red: 0.19, green: 0.31, blue: 0.49),
                Color(red: 0.29, green: 0.41, blue: 0.57)
            ]
        case .snow:
            return [
                Color(red: 0.26, green: 0.41, blue: 0.58),
                Color(red: 0.41, green: 0.56, blue: 0.71),
                Color(red: 0.58, green: 0.70, blue: 0.82)
            ]
        case .thunderstorm:
            return [
                Color(red: 0.10, green: 0.12, blue: 0.22),
                Color(red: 0.18, green: 0.21, blue: 0.35),
                Color(red: 0.27, green: 0.29, blue: 0.43)
            ]
        }
    }
}

// MARK: - Domain Weather Models

struct WeatherSnapshot {
    let city: SavedCity
    let fetchedAt: Date
    let currentTemp: Double
    let apparentTemp: Double
    let humidity: Int
    let windSpeedKmh: Double
    let windDirectionDegrees: Double
    let pressureHpa: Double
    let visibilityKm: Double
    let uvIndex: Double
    let precipitationMm: Double
    let isDay: Bool
    let wmoCode: Int
    let sunrise: Date?
    let sunset: Date?
    let todayHigh: Double
    let todayLow: Double
    let timezoneIdentifier: String
    let hourly: [HourlyPoint]
    let daily: [DailyPoint]

    var condition: WeatherCondition {
        WeatherCondition(wmoCode: wmoCode)
    }

    var windDirectionArabic: String {
        let directions = [
            "شمال", "شمال شرق", "شرق", "جنوب شرق",
            "جنوب", "جنوب غرب", "غرب", "شمال غرب"
        ]
        let normalized = windDirectionDegrees.truncatingRemainder(dividingBy: 360)
        let positive = normalized < 0 ? normalized + 360 : normalized
        let index = Int((positive + 22.5) / 45.0) % 8
        return directions[index]
    }

    var uvDescription: String {
        switch uvIndex {
        case ..<3: return "منخفض"
        case 3..<6: return "متوسط"
        case 6..<8: return "مرتفع"
        case 8..<11: return "مرتفع جداً"
        default: return "خطر"
        }
    }

    var pressureDescription: String {
        if pressureHpa < 1005 { return "منخفض" }
        if pressureHpa > 1020 { return "مرتفع" }
        return "طبيعي"
    }

    var weekMinTemp: Double {
        daily.map(\.minTemp).min() ?? todayLow
    }

    var weekMaxTemp: Double {
        daily.map(\.maxTemp).max() ?? todayHigh
    }
}

struct HourlyPoint: Identifiable {
    let id: Date
    let time: Date
    let temperature: Double
    let wmoCode: Int
    let precipitationProbability: Int
    let isDay: Bool

    var condition: WeatherCondition {
        WeatherCondition(wmoCode: wmoCode)
    }
}

struct DailyPoint: Identifiable {
    let id: Date
    let date: Date
    let wmoCode: Int
    let maxTemp: Double
    let minTemp: Double
    let precipitationProbability: Int
    let uvMax: Double

    var condition: WeatherCondition {
        WeatherCondition(wmoCode: wmoCode)
    }
}

// MARK: - Open-Meteo API DTOs

struct OpenMeteoForecastResponse: Decodable {
    let timezone: String?
    let current: OpenMeteoCurrent
    let hourly: OpenMeteoHourly
    let daily: OpenMeteoDaily
}

struct OpenMeteoCurrent: Decodable {
    let time: String
    let temperature_2m: Double
    let relative_humidity_2m: Double
    let apparent_temperature: Double
    let is_day: Int
    let precipitation: Double
    let weather_code: Int
    let surface_pressure: Double
    let wind_speed_10m: Double
    let wind_direction_10m: Double
}

struct OpenMeteoHourly: Decodable {
    let time: [String]
    let temperature_2m: [Double]
    let weather_code: [Int]
    let precipitation_probability: [Int?]?
    let is_day: [Int?]?
    let visibility: [Double?]?
    let uv_index: [Double?]?
}

struct OpenMeteoDaily: Decodable {
    let time: [String]
    let weather_code: [Int]
    let temperature_2m_max: [Double]
    let temperature_2m_min: [Double]
    let sunrise: [String]?
    let sunset: [String]?
    let uv_index_max: [Double?]?
    let precipitation_probability_max: [Int?]?
}

struct OpenMeteoGeocodingResponse: Decodable {
    let results: [OpenMeteoGeocodingResult]?
}

struct OpenMeteoGeocodingResult: Decodable {
    let id: Int
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String?
    let admin1: String?
}
