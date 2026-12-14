import CoreLocation
import Foundation
import Observation

@MainActor
@Observable
final class LocationManager: NSObject, @preconcurrency CLLocationManagerDelegate {
    enum Source: Equatable {
        case currentLocation
        case manual(String)
        case demo
    }

    static let shared = LocationManager()
    static let fallbackCoordinate = CLLocationCoordinate2D(latitude: 10.8700, longitude: 106.8030)

    private(set) var coordinate: CLLocationCoordinate2D?
    private(set) var source: Source?
    private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    private(set) var locationRevision = 0
    private(set) var statusMessage = "Requesting permission to find nearby restaurants…"

    var isUsingFallback: Bool { source == .demo }
    var hasUsableLocation: Bool { coordinate != nil }
    var displayLocationName: String? {
        switch source {
        case .currentLocation: "Current location"
        case let .manual(name): name
        case .demo: "Demo Location – Ho Chi Minh City"
        case nil: nil
        }
    }

    @ObservationIgnored private let manager: CLLocationManager
    @ObservationIgnored private var hasManualOverride = false

    override init() {
        manager = CLLocationManager()
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        authorizationStatus = manager.authorizationStatus
        requestPermissionIfNeeded()
    }

    func requestPermissionIfNeeded() {
        switch manager.authorizationStatus {
        case .notDetermined:
            statusMessage = "Allow location access to find nearby restaurants."
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            hasManualOverride = false
            statusMessage = "Getting your current location…"
            manager.startUpdatingLocation()
            manager.requestLocation()
        case .denied:
            statusMessage = "Location access is off. Choose a search location below."
        case .restricted:
            statusMessage = "Location access is restricted. Choose a search location below."
        @unknown default:
            statusMessage = "Choose a search location to find restaurants."
        }
    }

    func selectManualLocation(_ coordinate: CLLocationCoordinate2D, name: String) {
        guard CLLocationCoordinate2DIsValid(coordinate) else { return }
        hasManualOverride = true
        self.coordinate = coordinate
        source = .manual(name)
        statusMessage = "Searching near \(name)."
        locationRevision += 1
    }

    func useDemoLocation() {
        hasManualOverride = true
        coordinate = Self.fallbackCoordinate
        source = .demo
        statusMessage = "Demo Location – Ho Chi Minh City (not your GPS location)."
        locationRevision += 1
    }

    func prepareForCurrentLocationSearch() {
        hasManualOverride = false
        if source == .demo || source?.isManual == true {
            coordinate = nil
            source = nil
            locationRevision += 1
        }
        requestPermissionIfNeeded()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        requestPermissionIfNeeded()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard !hasManualOverride,
              let location = locations.last(where: {
                  CLLocationCoordinate2DIsValid($0.coordinate) &&
                  $0.horizontalAccuracy >= 0 &&
                  abs($0.timestamp.timeIntervalSinceNow) < 300
              }) else { return }
        let shouldRefreshSearch: Bool
        if let coordinate, source == .currentLocation {
            let previous = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            shouldRefreshSearch = previous.distance(from: location) >= 100
        } else {
            shouldRefreshSearch = true
        }
        coordinate = location.coordinate
        source = .currentLocation
        statusMessage = "Using your current location."
        if shouldRefreshSearch { locationRevision += 1 }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard coordinate == nil else { return }
        if let error = error as? CLError, error.code == .denied {
            statusMessage = "Location access is unavailable. Choose a search location below."
        } else {
            statusMessage = "Couldn't determine your location. Retry or choose a search location below."
        }
    }
}

private extension LocationManager.Source {
    var isManual: Bool {
        if case .manual = self { return true }
        return false
    }
}
