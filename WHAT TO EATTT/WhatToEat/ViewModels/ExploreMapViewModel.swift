import CoreLocation
import MapKit
import Observation
import SwiftUI

@MainActor
@Observable
final class ExploreMapViewModel {
    private(set) var request: FoodSearchRequest
    let locationManager: LocationManager

    private(set) var places: [PlaceDTO] = []
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var errorMessage: String?
    private(set) var resultMessage: String?
    private(set) var selectedPlaceID: String?
    private(set) var searchCenter: CLLocationCoordinate2D?
    private(set) var nextPageToken: String?
    private(set) var isUsingDemoData = false
    private(set) var isAPIConfigurationMissing = false
    private(set) var locationNeedsAttention = false
    var cameraPosition: MapCameraPosition = .automatic

    var canLoadMore: Bool { nextPageToken != nil && !isUsingDemoData }
    var locationLabel: String { locationManager.displayLocationName ?? "Location not selected" }

    @ObservationIgnored private let service: GooglePlacesService

    init(
        request: FoodSearchRequest,
        locationManager: LocationManager? = nil,
        service: GooglePlacesService = GooglePlacesService()
    ) {
        self.request = request
        self.locationManager = locationManager ?? LocationManager.shared
        self.service = service
    }

    func loadPlaces() async {
        guard !isLoading else { return }
        isLoading = true
        isLoadingMore = false
        errorMessage = nil
        resultMessage = nil
        isAPIConfigurationMissing = false
        defer { isLoading = false }

        if isUsingDemoData && !locationManager.isUsingFallback {
            locationManager.useDemoLocation()
        }
        guard let center = locationManager.coordinate else {
            locationNeedsAttention = true
            if locationManager.authorizationStatus == .denied || locationManager.authorizationStatus == .restricted {
                errorMessage = "Location permission is unavailable. Choose a search location or use the clearly labeled demo area."
            } else {
                locationManager.requestPermissionIfNeeded()
                errorMessage = "Waiting for a valid location from your device or Simulator. Choose a search location if it does not arrive."
            }
            return
        }
        locationNeedsAttention = false
        searchCenter = center
        selectedPlaceID = nil
        cameraPosition = .region(region(center: center))

        do {
            let result: PlaceSearchResult
            if isUsingDemoData {
                result = try service.loadDemoPlaces(request: request, center: center)
            } else {
                result = try await service.searchPlaces(request: request, center: center)
            }
            places = unique(result.places)
            nextPageToken = result.nextPageToken
            resultMessage = result.message
            isUsingDemoData = result.kind == .offlineSample
        } catch {
            places = []
            nextPageToken = nil
            errorMessage = error.localizedDescription
            isAPIConfigurationMissing = (error as? GooglePlacesServiceError) == .apiConfigurationRequired
        }
    }

    func loadMore() async {
        guard !isLoading, !isLoadingMore, let pageToken = nextPageToken,
              let center = searchCenter else { return }
        isLoadingMore = true
        errorMessage = nil
        defer { isLoadingMore = false }
        do {
            let result = try await service.searchPlaces(request: request, center: center, pageToken: pageToken)
            places = unique(places + result.places)
            nextPageToken = result.nextPageToken
            resultMessage = request.dish == nil
                ? "\(places.count) live Google Places results matching \(request.filter.foodType.title) · menus are not verified."
                : "\(places.count) live Google Places dish-search results · menu availability is not confirmed."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func focus(on place: PlaceDTO, clusteredCount: Int = 1) {
        selectedPlaceID = place.id
        let span = clusteredCount > 1 ? 0.004 : 0.012
        cameraPosition = .region(
            MKCoordinateRegion(
                center: place.coordinate,
                span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
            )
        )
    }

    func setRadius(_ radius: Double) async {
        guard [1.0, 3.0, 5.0, 10.0].contains(radius) else { return }
        request.filter.radiusKm = radius
        await loadPlaces()
    }

    func enableDemoMode() async {
        isUsingDemoData = true
        locationManager.useDemoLocation()
        await loadPlaces()
    }

    func chooseManualLocation(_ searchText: String) async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            errorMessage = "Enter a place, district, or address to search near."
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let searchRequest = MKLocalSearch.Request()
            searchRequest.naturalLanguageQuery = query
            let response = try await MKLocalSearch(request: searchRequest).start()
            guard let item = response.mapItems.first,
                  CLLocationCoordinate2DIsValid(item.placemark.coordinate) else {
                errorMessage = "No matching location was found. Try a nearby district or landmark."
                return
            }
            isUsingDemoData = false
            locationManager.selectManualLocation(item.placemark.coordinate, name: item.name ?? query)
            isLoading = false
            await loadPlaces()
        } catch {
            errorMessage = "Couldn't find that search location. Check the spelling or try a nearby landmark."
        }
    }

    func requestCurrentLocation() {
        isUsingDemoData = false
        locationNeedsAttention = true
        errorMessage = "Waiting for a valid location from your device or Simulator."
        locationManager.prepareForCurrentLocationSearch()
    }

    func retry() async {
        await loadPlaces()
    }

    private func unique(_ incoming: [PlaceDTO]) -> [PlaceDTO] {
        var byID: [String: PlaceDTO] = [:]
        for place in incoming where !place.id.isEmpty {
            byID[place.id] = place
        }
        return byID.values.sorted { $0.distanceKm < $1.distanceKm }
    }

    private func region(center: CLLocationCoordinate2D) -> MKCoordinateRegion {
        let latitudeDelta = max(0.012, request.filter.radiusKm * 2.2 / 111)
        let longitudeScale = max(0.25, cos(center.latitude * .pi / 180))
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: latitudeDelta, longitudeDelta: latitudeDelta / longitudeScale)
        )
    }
}
