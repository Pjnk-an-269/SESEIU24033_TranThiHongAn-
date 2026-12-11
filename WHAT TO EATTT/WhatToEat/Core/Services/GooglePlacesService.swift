import CoreLocation
import Foundation

struct PlaceSearchResult: Sendable {
    let places: [PlaceDTO]
    let usedMockData: Bool
    let message: String?
}

struct GooglePlacesService: Sendable {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func searchPlaces(request: FoodSearchRequest, center: CLLocationCoordinate2D) async throws -> PlaceSearchResult {
        guard !APIConstants.googlePlacesAPIKey.isEmpty else {
            return try loadMockPlaces(request: request, center: center, message: "Using sample places. Add a Google Places API key to enable live search.")
        }

        var urlRequest = URLRequest(url: APIConstants.placesSearchURL)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 20
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(APIConstants.googlePlacesAPIKey, forHTTPHeaderField: "X-Goog-Api-Key")
        urlRequest.setValue(
            "places.id,places.displayName,places.formattedAddress,places.location,places.rating,places.userRatingCount,places.priceLevel,places.currentOpeningHours",
            forHTTPHeaderField: "X-Goog-FieldMask"
        )
        urlRequest.httpBody = try JSONEncoder().encode(SearchTextBody(request: request, center: center))

        do {
            let (data, response) = try await session.data(for: urlRequest)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200..<300).contains(httpResponse.statusCode) else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
                return try loadMockPlaces(request: request, center: center, message: "Live search is unavailable (HTTP \(statusCode)). Showing sample places.")
            }

            let decoded = try JSONDecoder().decode(GooglePlacesResponse.self, from: data)
            let places = decoded.places.map { $0.asPlaceDTO(measuredFrom: center) }
                .sorted { $0.distanceKm < $1.distanceKm }
            return PlaceSearchResult(places: places, usedMockData: false, message: nil)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            return try loadMockPlaces(request: request, center: center, message: "Live search couldn't connect. Showing sample places.")
        }
    }

    private func loadMockPlaces(request: FoodSearchRequest, center: CLLocationCoordinate2D, message: String) throws -> PlaceSearchResult {
        guard let url = Bundle.main.url(forResource: "mock_places", withExtension: "json") else {
            throw PlaceSearchError.missingMockData
        }
        let data = try Data(contentsOf: url)
        let mockPlaces = try JSONDecoder().decode([PlaceDTO].self, from: data)
        var matchingPlaces: [PlaceDTO] = []

        for mockPlaceDTO in mockPlaces {
            let place = mockPlaceDTO.measured(from: center)
            guard place.distanceKm <= request.filter.radiusKm else { continue }
            if request.filter.openNow && place.isOpenNow != true { continue }
            guard let priceLevel = place.priceLevel,
                  request.filter.priceLevels.contains(priceLevel) else { continue }
            guard mockPlace(place, matches: request) else { continue }
            matchingPlaces.append(place)
        }

        matchingPlaces.sort { $0.distanceKm < $1.distanceKm }
        return PlaceSearchResult(places: matchingPlaces, usedMockData: true, message: message)
    }
}

private func mockPlace(_ place: PlaceDTO, matches request: FoodSearchRequest) -> Bool {
    guard let serves = place.serves else { return true }
    let wantedDishes = request.dish.map { [$0] } ?? request.filter.foodType.keywords

    for wantedDish in wantedDishes {
        for servedDish in serves {
            if servedDish.localizedCaseInsensitiveContains(wantedDish)
                || wantedDish.localizedCaseInsensitiveContains(servedDish) {
                return true
            }
        }
    }
    return false
}

private struct SearchTextBody: Encodable {
    let textQuery: String
    let languageCode = "en"
    let openNow: Bool
    let priceLevels: [String]
    let locationBias: LocationBias

    init(request: FoodSearchRequest, center: CLLocationCoordinate2D) {
        textQuery = request.textQuery
        openNow = request.filter.openNow
        priceLevels = request.filter.priceLevels
        locationBias = LocationBias(
            circle: SearchCircle(
                center: SearchCoordinate(latitude: center.latitude, longitude: center.longitude),
                radius: request.filter.radiusKm * 1_000
            )
        )
    }

    enum CodingKeys: String, CodingKey {
        case textQuery
        case languageCode
        case openNow
        case priceLevels
        case locationBias
    }
}

private struct LocationBias: Encodable {
    let circle: SearchCircle
}

private struct SearchCircle: Encodable {
    let center: SearchCoordinate
    let radius: Double
}

private struct SearchCoordinate: Encodable {
    let latitude: Double
    let longitude: Double
}

private struct GooglePlacesResponse: Decodable {
    let places: [GooglePlace]
}

private struct GooglePlace: Decodable {
    let id: String
    let displayName: LocalizedText?
    let formattedAddress: String?
    let location: GoogleCoordinate?
    let rating: Double?
    let userRatingCount: Int?
    let priceLevel: String?
    let currentOpeningHours: CurrentOpeningHours?

    func asPlaceDTO(measuredFrom center: CLLocationCoordinate2D) -> PlaceDTO {
        let latitude = location?.latitude ?? center.latitude
        let longitude = location?.longitude ?? center.longitude
        let raw = PlaceDTO(
            id: id,
            name: displayName?.text ?? "Unnamed restaurant",
            address: formattedAddress ?? "Address unavailable",
            latitude: latitude,
            longitude: longitude,
            rating: rating,
            ratingCount: userRatingCount,
            priceLevel: priceLevel,
            isOpenNow: currentOpeningHours?.openNow,
            distanceKm: 0
        )
        return raw.measured(from: center)
    }
}

private struct LocalizedText: Decodable {
    let text: String
}

private struct GoogleCoordinate: Decodable {
    let latitude: Double
    let longitude: Double
}

private struct CurrentOpeningHours: Decodable {
    let openNow: Bool?
}

private enum PlaceSearchError: LocalizedError {
    case missingMockData

    var errorDescription: String? {
        "Sample place data is missing from the app bundle."
    }
}
