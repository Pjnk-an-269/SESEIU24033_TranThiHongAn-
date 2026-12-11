import CoreLocation
import Foundation
import Observation

@MainActor
@Observable
final class LocationManager: NSObject, @preconcurrency CLLocationManagerDelegate {
    static let shared = LocationManager()

    static let fallbackCoordinate = CLLocationCoordinate2D(latitude: 10.8700, longitude: 106.8030)

    private(set) var coordinate = LocationManager.fallbackCoordinate
    private(set) var isUsingFallback = true
    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var statusMessage = "Using the default area near Thu Duc City."

    @ObservationIgnored private let manager: CLLocationManager

    private override init() {
        manager = CLLocationManager()
        super.init()
        manager.delegate = self
        authorizationStatus = manager.authorizationStatus

        #if targetEnvironment(simulator)
        useFallback(message: "Using the default area near Thu Duc City in Simulator.")
        #else
        requestPermissionIfNeeded()
        #endif
    }

    func requestPermissionIfNeeded() {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            useFallback(message: "Location is unavailable. Showing places near Thu Duc City.")
        @unknown default:
            useFallback(message: "Showing places near Thu Duc City.")
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            useFallback(message: "Location is unavailable. Showing places near Thu Duc City.")
        case .notDetermined:
            break
        @unknown default:
            useFallback(message: "Showing places near Thu Duc City.")
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last,
              CLLocationCoordinate2DIsValid(location.coordinate) else { return }
        coordinate = location.coordinate
        isUsingFallback = false
        statusMessage = "Using your current location."
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        useFallback(message: "Couldn't determine your location. Showing places near Thu Duc City.")
    }

    private func useFallback(message: String) {
        coordinate = Self.fallbackCoordinate
        isUsingFallback = true
        statusMessage = message
    }
}
