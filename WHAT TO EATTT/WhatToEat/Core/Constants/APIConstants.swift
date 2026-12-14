import Foundation

enum APIConstants {
    static let placesSearchURL = URL(string: "https://places.googleapis.com/v1/places:searchText")
    static let placesNearbySearchURL = URL(string: "https://places.googleapis.com/v1/places:searchNearby")

    /// Supplied through the app's Info.plist at build time. An empty value is
    /// reported as an API configuration issue until the user explicitly selects Demo Mode.
    static let googlePlacesAPIKey =
        (Bundle.main.object(forInfoDictionaryKey: "GOOGLE_PLACES_API_KEY") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    static var hasGooglePlacesAPIKey: Bool { !googlePlacesAPIKey.isEmpty }

    static let geminiAPIKey =
        (Bundle.main.object(forInfoDictionaryKey: "GEMINI_API_KEY") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

    static let geminiModel =
        (Bundle.main.object(forInfoDictionaryKey: "GEMINI_MODEL") as? String ?? "gemini-flash-latest")
            .trimmingCharacters(in: .whitespacesAndNewlines)
}
