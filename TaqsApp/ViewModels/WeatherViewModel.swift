import Foundation
import SwiftUI

@MainActor
final class WeatherViewModel: ObservableObject {
    @Published var currentCity: SavedCity
    @Published var savedCities: [SavedCity]
    @Published var snapshot: WeatherSnapshot?
    @Published var unit: TemperatureUnit {
        didSet { saveUnit() }
    }

    @Published var isLoading = false
    @Published var isLocating = false
    @Published var errorMessage: String?

    @Published var searchResults: [SavedCity] = []
    @Published var isSearching = false
    @Published var searchError: String?

    private let weatherService: WeatherService
    private let locationService: LocationService
    private let defaults: UserDefaults

    private let savedCitiesKey = "taqs.saved_cities.v1"
    private let selectedCityKey = "taqs.selected_city.v1"
    private let unitKey = "taqs.temperature_unit.v1"

    init(
        weatherService: WeatherService = WeatherService(),
        locationService: LocationService = LocationService(),
        defaults: UserDefaults = .standard
    ) {
        self.weatherService = weatherService
        self.locationService = locationService
        self.defaults = defaults

        if let rawUnit = defaults.string(forKey: unitKey),
           let storedUnit = TemperatureUnit(rawValue: rawUnit) {
            self.unit = storedUnit
        } else {
            self.unit = .celsius
        }

        let loadedCities: [SavedCity]
        if let data = defaults.data(forKey: savedCitiesKey),
           let decoded = try? JSONDecoder().decode([SavedCity].self, from: data),
           !decoded.isEmpty {
            loadedCities = decoded
        } else {
            loadedCities = [.defaultCity]
        }
        self.savedCities = loadedCities

        if let data = defaults.data(forKey: selectedCityKey),
           let decoded = try? JSONDecoder().decode(SavedCity.self, from: data) {
            self.currentCity = decoded
        } else {
            self.currentCity = loadedCities.first ?? .defaultCity
        }
    }

    func loadInitialWeather() async {
        if snapshot == nil {
            await refresh()
        }
    }

    func refresh() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let result = try await weatherService.fetchWeather(for: currentCity)
            snapshot = result
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func selectCity(_ city: SavedCity) async {
        currentCity = city
        saveSelectedCity()

        if !savedCities.contains(where: { $0.id == city.id }) {
            savedCities.insert(city, at: 0)
            saveCities()
        }

        await refresh()
    }

    func removeCity(_ city: SavedCity) {
        savedCities.removeAll { $0.id == city.id }
        if savedCities.isEmpty {
            savedCities = [.defaultCity]
        }
        saveCities()

        if currentCity.id == city.id, let fallback = savedCities.first {
            currentCity = fallback
            saveSelectedCity()
            Task {
                await refresh()
            }
        }
    }

    func useCurrentLocation() async -> Bool {
        isLocating = true
        errorMessage = nil
        defer { isLocating = false }

        do {
            let city = try await locationService.fetchCurrentCity()
            savedCities.removeAll { $0.isCurrentLocation }
            savedCities.insert(city, at: 0)
            currentCity = city
            saveCities()
            saveSelectedCity()
            await refresh()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func search(query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else {
            searchResults = []
            searchError = nil
            return
        }

        isSearching = true
        searchError = nil
        defer { isSearching = false }

        do {
            searchResults = try await weatherService.searchCities(query: trimmed)
        } catch {
            searchError = error.localizedDescription
            searchResults = []
        }
    }

    func clearSearch() {
        searchResults = []
        searchError = nil
    }

    func toggleUnit() {
        unit = unit == .celsius ? .fahrenheit : .celsius
    }

    func formatTemp(_ celsiusValue: Double, showUnit: Bool = false) -> String {
        unit.format(celsiusValue, showUnit: showUnit)
    }

    // MARK: - Persistence

    private func saveCities() {
        if let data = try? JSONEncoder().encode(savedCities) {
            defaults.set(data, forKey: savedCitiesKey)
        }
    }

    private func saveSelectedCity() {
        if let data = try? JSONEncoder().encode(currentCity) {
            defaults.set(data, forKey: selectedCityKey)
        }
    }

    private func saveUnit() {
        defaults.set(unit.rawValue, forKey: unitKey)
    }
}
