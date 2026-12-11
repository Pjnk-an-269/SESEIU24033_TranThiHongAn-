import Foundation

enum APIConstants {
    static let placesSearchURL = URL(string: "https://places.googleapis.com/v1/places:searchText")!

    /// Supply this value through the app's Info.plist at build time. An empty value
    /// intentionally enables the bundled offline demo data.
    static let googlePlacesAPIKey =
        (Bundle.main.object(forInfoDictionaryKey: "GOOGLE_PLACES_API_KEY") as? String ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
}
