import CoreLocation
import Foundation

enum PlaceSearchKind: Sendable, Equatable {
    case textSearch
    case nearbyRestaurants
    case offlineSample
}

struct PlaceSearchResult: Sendable {
    let places: [PlaceDTO]
    let kind: PlaceSearchKind
    let nextPageToken: String?
    let message: String
}

enum GooglePlacesServiceError: LocalizedError, Equatable {
    case apiConfigurationRequired
    case invalidResponse
    case invalidData
    case requestFailed(String)
    case httpStatus(Int, String)
    case missingSampleData

    var errorDescription: String? {
        switch self {
        case .apiConfigurationRequired:
            "Google Places API is not configured. Add a key to Configuration/Secrets.xcconfig, or choose Demo Mode."
        case .invalidResponse:
            "Google Places returned an invalid server response. Please try again."
        case .invalidData:
            "Google Places returned data the app could not read. Check the field mask and try again."
        case let .requestFailed(message):
            message
        case let .httpStatus(code, message):
            "Google Places request failed (HTTP \(code)): \(message)"
        case .missingSampleData:
            "Offline sample places are missing from the app bundle."
        }
    }
}

struct GooglePlacesService: Sendable {
    static let textSearchURL = APIConstants.placesSearchURL
    static let nearbySearchURL = APIConstants.placesNearbySearchURL
    static let placeFieldMask = "places.id,places.displayName,places.formattedAddress,places.location,places.rating,places.userRatingCount,places.priceLevel,places.currentOpeningHours.openNow,places.currentOpeningHours.weekdayDescriptions,places.regularOpeningHours.weekdayDescriptions,places.googleMapsUri,places.photos.name,places.photos.authorAttributions"

    private let session: URLSession
    private let apiKey: String

    init(session: URLSession = .shared, apiKey: String = APIConstants.googlePlacesAPIKey) {
        self.session = session
        self.apiKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func searchPlaces(
        request: FoodSearchRequest,
        center: CLLocationCoordinate2D,
        pageToken: String? = nil
    ) async throws -> PlaceSearchResult {
        guard !apiKey.isEmpty else { throw GooglePlacesServiceError.apiConfigurationRequired }
        let hasDish = request.dish?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        let isTextSearch = hasDish || request.filter.foodType != .all
        if pageToken != nil && !isTextSearch {
            // Nearby Search (New) does not support page tokens.
            return PlaceSearchResult(places: [], kind: .nearbyRestaurants, nextPageToken: nil, message: "Google's Nearby Search returned its available results.")
        }

        guard let url = isTextSearch ? Self.textSearchURL : Self.nearbySearchURL else {
            throw GooglePlacesServiceError.invalidResponse
        }
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 25
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(apiKey, forHTTPHeaderField: "X-Goog-Api-Key")
        let fieldMask = isTextSearch ? "\(Self.placeFieldMask),nextPageToken" : Self.placeFieldMask
        urlRequest.setValue(fieldMask, forHTTPHeaderField: "X-Goog-FieldMask")

        let body: Data
        if isTextSearch {
            body = try JSONEncoder().encode(TextSearchBody(request: request, center: center, pageToken: pageToken))
        } else {
            body = try JSONEncoder().encode(NearbySearchBody(request: request, center: center))
        }
        urlRequest.httpBody = body

        log("query=\(request.dish ?? request.filter.foodType.searchDescription) center=\(center.latitude),\(center.longitude) radiusKm=\(request.filter.radiusKm) page=\(pageToken == nil ? "first" : "next")")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError {
            let message = error.code == .timedOut
                ? "Google Places request timed out. Check your connection and retry."
                : "Couldn't reach Google Places. Check your network connection and retry."
            log("networkError=\(error.code == .timedOut ? "timeout" : error.code.rawValue.description)")
            throw GooglePlacesServiceError.requestFailed(message)
        } catch {
            log("networkError=\(sanitized(error.localizedDescription))")
            throw GooglePlacesServiceError.requestFailed("Couldn't reach Google Places. Check your network connection and retry.")
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw GooglePlacesServiceError.invalidResponse
        }
        log("httpStatus=\(httpResponse.statusCode)")
        guard (200..<300).contains(httpResponse.statusCode) else {
            let detail = errorMessage(from: data) ?? defaultMessage(for: httpResponse.statusCode)
            let safeDetail = sanitized(detail)
            log("apiError=\(safeDetail)")
            throw GooglePlacesServiceError.httpStatus(httpResponse.statusCode, safeDetail)
        }

        let decoded: GooglePlacesResponse
        do {
            decoded = try JSONDecoder().decode(GooglePlacesResponse.self, from: data)
        } catch {
            log("decodeError=\(sanitized(error.localizedDescription))")
            throw GooglePlacesServiceError.invalidData
        }

        let radius = max(0, request.filter.radiusKm) * 1_000
        var places: [PlaceDTO] = []
        for googlePlace in decoded.places ?? [] {
            guard let place = googlePlace.asPlaceDTO(measuredFrom: center),
                  place.distanceKm * 1_000 <= radius else { continue }
            if request.filter.openNow && place.isOpenNow == false { continue }
            if let priceLevel = place.priceLevel,
               !request.filter.priceLevels.contains(priceLevel) { continue }
            places.append(place)
        }
        places.sort { $0.distanceKm < $1.distanceKm }
        log("resultCount=\(places.count)")

        let kind: PlaceSearchKind = isTextSearch ? .textSearch : .nearbyRestaurants
        let message: String
        if hasDish {
            message = "Live Google Places dish-search results · results do not confirm menu availability."
        } else if isTextSearch {
            message = "Live Google Places results matching \(request.filter.foodType.title) · menus are not verified."
        } else if request.filter.openNow {
            message = "Live nearby restaurant results · places with unknown opening status may still appear."
        } else {
            message = "Live Google Places results · sorted by distance."
        }
        return PlaceSearchResult(places: places, kind: kind, nextPageToken: isTextSearch ? decoded.nextPageToken : nil, message: message)
    }

    func loadDemoPlaces(request: FoodSearchRequest, center: CLLocationCoordinate2D) throws -> PlaceSearchResult {
        guard let url = Bundle.main.url(forResource: "mock_places", withExtension: "json") else {
            throw GooglePlacesServiceError.missingSampleData
        }
        let data = try Data(contentsOf: url)
        let mockPlaces = try JSONDecoder().decode([PlaceDTO].self, from: data)
        var matchingPlaces: [PlaceDTO] = []
        for mockPlaceDTO in mockPlaces {
            let place = mockPlaceDTO.measured(from: center)
            guard place.distanceKm <= request.filter.radiusKm else { continue }
            if request.filter.openNow && place.isOpenNow != true { continue }
            if let priceLevel = place.priceLevel,
               !request.filter.priceLevels.contains(priceLevel) { continue }
            guard mockPlace(place, matches: request) else { continue }
            matchingPlaces.append(place)
        }
        matchingPlaces.sort { $0.distanceKm < $1.distanceKm }
        return PlaceSearchResult(
            places: matchingPlaces,
            kind: .offlineSample,
            nextPageToken: nil,
            message: "Demo Mode – Showing sample restaurants near Demo Location – Ho Chi Minh City."
        )
    }

    private func errorMessage(from data: Data) -> String? {
        guard let response = try? JSONDecoder().decode(GoogleErrorResponse.self, from: data) else { return nil }
        return response.error.message ?? response.error.status
    }

    private func defaultMessage(for statusCode: Int) -> String {
        switch statusCode {
        case 400: "The search request was rejected. Check its parameters."
        case 401: "The API key was not accepted. Check the key configuration."
        case 403: "Access was denied. Check Places API (New), billing, and API key restrictions in Google Cloud."
        case 429: "Google Places rate limit reached. Wait briefly and retry."
        case 500...599: "Google Places is temporarily unavailable. Retry in a moment."
        default: "The request could not be completed."
        }
    }

    private func sanitized(_ message: String) -> String {
        guard !apiKey.isEmpty else { return message }
        return message.replacingOccurrences(of: apiKey, with: "[REDACTED]")
    }

    private func log(_ message: String) {
        #if DEBUG
        print("[GooglePlaces] \(message)")
        #endif
    }
}

private func mockPlace(_ place: PlaceDTO, matches request: FoodSearchRequest) -> Bool {
    guard let serves = place.serves else { return request.dish == nil }
    let wantedDishes = request.dish.map { [$0] } ?? request.filter.foodType.keywords
    return wantedDishes.contains { wantedDish in
        serves.contains { servedDish in
            let wanted = normalizeSearchText(wantedDish)
            let served = normalizeSearchText(servedDish)
            return !wanted.isEmpty && !served.isEmpty && (served.contains(wanted) || wanted.contains(served))
        }
    }
}

private func normalizeSearchText(_ value: String) -> String {
    value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        .joined(separator: " ")
}

private struct TextSearchBody: Encodable {
    let textQuery: String
    let languageCode = "en"
    let regionCode = "VN"
    let pageSize = 20
    let pageToken: String?
    let openNow: Bool
    let priceLevels: [String]
    let locationBias: SearchLocationCircle

    init(request: FoodSearchRequest, center: CLLocationCoordinate2D, pageToken: String?) {
        textQuery = request.dish.map { "\($0) restaurants near me" } ?? "\(request.filter.foodType.searchDescription) near me"
        self.pageToken = pageToken
        openNow = request.filter.openNow
        priceLevels = request.filter.priceLevels
        locationBias = SearchLocationCircle(center: SearchCoordinate(latitude: center.latitude, longitude: center.longitude), radius: request.filter.radiusKm * 1_000)
    }
}

private struct NearbySearchBody: Encodable {
    let languageCode = "en"
    let regionCode = "VN"
    let includedTypes = ["restaurant"]
    let maxResultCount = 20
    let rankPreference = "DISTANCE"
    let locationRestriction: SearchLocationCircle

    init(request: FoodSearchRequest, center: CLLocationCoordinate2D) {
        locationRestriction = SearchLocationCircle(center: SearchCoordinate(latitude: center.latitude, longitude: center.longitude), radius: request.filter.radiusKm * 1_000)
    }
}

private struct SearchLocationCircle: Encodable {
    let circle: SearchCircle

    init(center: SearchCoordinate, radius: Double) {
        circle = SearchCircle(center: center, radius: radius)
    }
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
    let places: [GooglePlace]?
    let nextPageToken: String?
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
    let regularOpeningHours: RegularOpeningHours?
    let googleMapsUri: String?
    let photos: [GooglePlacePhoto]?

    func asPlaceDTO(measuredFrom center: CLLocationCoordinate2D) -> PlaceDTO? {
        guard let latitude = location?.latitude,
              let longitude = location?.longitude,
              latitude.isFinite, (-90...90).contains(latitude),
              longitude.isFinite, (-180...180).contains(longitude) else { return nil }
        let photo = photos?.first
        return PlaceDTO(
            id: id,
            name: displayName?.text ?? "Unnamed restaurant",
            address: formattedAddress ?? "Address unavailable",
            latitude: latitude,
            longitude: longitude,
            rating: rating,
            ratingCount: userRatingCount,
            priceLevel: priceLevel,
            isOpenNow: currentOpeningHours?.openNow,
            distanceKm: 0,
            openingHours: regularOpeningHours?.weekdayDescriptions ?? currentOpeningHours?.weekdayDescriptions,
            googleMapsURI: googleMapsUri,
            photoResourceName: photo?.name,
            photoAttribution: photo?.authorAttributions?.first?.displayName,
            photoAttributionURI: photo?.authorAttributions?.first?.uri
        ).measured(from: center)
    }
}

private struct LocalizedText: Decodable { let text: String }
private struct GoogleCoordinate: Decodable { let latitude: Double; let longitude: Double }
private struct CurrentOpeningHours: Decodable { let openNow: Bool?; let weekdayDescriptions: [String]? }
private struct RegularOpeningHours: Decodable { let weekdayDescriptions: [String]? }
private struct GooglePlacePhoto: Decodable { let name: String?; let authorAttributions: [GooglePhotoAttribution]? }
private struct GooglePhotoAttribution: Decodable { let displayName: String?; let uri: String? }
private struct GoogleErrorResponse: Decodable {
    let error: GoogleError
    struct GoogleError: Decodable { let message: String?; let status: String? }
}
