import Foundation

enum GoogleMapsURLBuilder {
    static func locationURL(for place: PlaceDTO) -> URL? {
        if let official = validatedGoogleURL(place.googleMapsURI) {
            return official
        }
        return searchURL(for: place)
    }

    static func searchURL(for place: PlaceDTO) -> URL? {
        guard !place.isSamplePlace,
              !place.placeID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.google.com"
        components.path = "/maps/search/"
        components.queryItems = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(name: "query", value: place.restaurantName),
            URLQueryItem(name: "query_place_id", value: place.placeID)
        ]
        return components.url
    }

    static func directionsURL(for place: PlaceDTO) -> URL? {
        guard !place.isSamplePlace,
              !place.placeID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              place.latitude.isFinite, (-90...90).contains(place.latitude),
              place.longitude.isFinite, (-180...180).contains(place.longitude) else { return nil }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.google.com"
        components.path = "/maps/dir/"
        components.queryItems = [
            URLQueryItem(name: "api", value: "1"),
            URLQueryItem(name: "destination", value: "\(place.latitude),\(place.longitude)"),
            URLQueryItem(name: "destination_place_id", value: place.placeID)
        ]
        return components.url
    }

    static func photoMediaURL(for resourceName: String, apiKey: String = APIConstants.googlePlacesAPIKey) -> URL? {
        guard !apiKey.isEmpty,
              resourceName.hasPrefix("places/"),
              !resourceName.contains("..") else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "places.googleapis.com"
        components.path = "/v1/\(resourceName)/media"
        components.queryItems = [
            URLQueryItem(name: "maxWidthPx", value: "1200"),
            URLQueryItem(name: "key", value: apiKey)
        ]
        return components.url
    }

    private static func validatedGoogleURL(_ value: String?) -> URL? {
        guard let value, let url = URL(string: value),
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == "https",
              let host = components.host?.lowercased(),
              host == "google.com" || host.hasSuffix(".google.com") else { return nil }
        return url
    }
}
