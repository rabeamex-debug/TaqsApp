import CoreLocation
import Foundation

enum LocationServiceError: LocalizedError {
    case permissionDenied
    case locationUnavailable
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "تم رفض صلاحية الموقع. يمكنك تفعيلها من إعدادات الآيفون أو البحث عن المدينة يدوياً."
        case .locationUnavailable:
            return "تعذر تحديد موقعك الحالي. حاول مرة أخرى أو اختر مدينتك من البحث."
        case .failed(let message):
            return message
        }
    }
}

final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()

    private var authorizationContinuation: CheckedContinuation<CLAuthorizationStatus, Never>?
    private var locationContinuation: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func fetchCurrentCity() async throws -> SavedCity {
        var status = manager.authorizationStatus

        if status == .notDetermined {
            status = await requestAuthorization()
        }

        guard status == .authorizedWhenInUse || status == .authorizedAlways else {
            throw LocationServiceError.permissionDenied
        }

        let location = try await requestSingleLocation()
        let place = await reverseGeocode(location: location)

        return SavedCity(
            id: "current_location",
            name: place.name,
            region: place.region,
            country: place.country,
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            isCurrentLocation: true
        )
    }

    private func requestAuthorization() async -> CLAuthorizationStatus {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async {
                if self.manager.authorizationStatus != .notDetermined {
                    continuation.resume(returning: self.manager.authorizationStatus)
                    return
                }
                self.authorizationContinuation = continuation
                self.manager.requestWhenInUseAuthorization()
            }
        }
    }

    private func requestSingleLocation() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.main.async {
                if let existing = self.locationContinuation {
                    existing.resume(throwing: LocationServiceError.failed("تم إلغاء الطلب السابق للموقع."))
                }
                self.locationContinuation = continuation
                self.manager.requestLocation()
            }
        }
    }

    private func reverseGeocode(location: CLLocation) async -> (name: String, region: String, country: String) {
        let arabicLocale = Locale(identifier: "ar")
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location, preferredLocale: arabicLocale)
            if let first = placemarks.first {
                let city = first.locality ?? first.subAdministrativeArea ?? first.administrativeArea ?? "موقعي الحالي"
                let region = first.administrativeArea ?? ""
                let country = first.country ?? ""
                return (city, region, country)
            }
        } catch {
            // Fall back to a generic label if reverse geocoding is unavailable.
        }
        return ("موقعي الحالي", "", "")
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        guard status != .notDetermined else { return }
        DispatchQueue.main.async {
            if let continuation = self.authorizationContinuation {
                self.authorizationContinuation = nil
                continuation.resume(returning: status)
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        DispatchQueue.main.async {
            guard let continuation = self.locationContinuation else { return }
            self.locationContinuation = nil
            if let latest = locations.first {
                continuation.resume(returning: latest)
            } else {
                continuation.resume(throwing: LocationServiceError.locationUnavailable)
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async {
            guard let continuation = self.locationContinuation else { return }
            self.locationContinuation = nil
            if let clError = error as? CLError, clError.code == .denied {
                continuation.resume(throwing: LocationServiceError.permissionDenied)
            } else {
                continuation.resume(throwing: LocationServiceError.locationUnavailable)
            }
        }
    }
}
