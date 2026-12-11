import CoreLocation
import MapKit
import Observation
import SwiftUI

@MainActor
@Observable
final class ExploreMapViewModel {
    let request: FoodSearchRequest
    let locationManager: LocationManager

    private(set) var places: [PlaceDTO] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var resultMessage: String?
    private(set) var selectedPlaceID: String?
    var cameraPosition: MapCameraPosition = .automatic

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
        errorMessage = nil
        defer { isLoading = false }

        do {
            let center = locationManager.coordinate
            let result = try await service.searchPlaces(request: request, center: center)
            places = result.places
            resultMessage = result.message
            let mapRegion = MKCoordinateRegion(
                center: center,
                span: MKCoordinateSpan(latitudeDelta: 0.07, longitudeDelta: 0.07)
            )
            cameraPosition = .region(mapRegion)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func focus(on place: PlaceDTO) {
        selectedPlaceID = place.id
        cameraPosition = .region(
            MKCoordinateRegion(
                center: place.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
            )
        )
    }

    func retry() async {
        await loadPlaces()
    }
}
