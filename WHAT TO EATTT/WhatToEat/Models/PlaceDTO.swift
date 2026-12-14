import Foundation
import CoreLocation

struct PlaceDTO: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let address: String
    let latitude: Double
    let longitude: Double
    let rating: Double?
    let ratingCount: Int?
    let priceLevel: String?
    let isOpenNow: Bool?
    var distanceKm: Double
    var serves: [String]? = nil
    var openingHours: [String]? = nil
    var googleMapsURI: String? = nil
    var photoResourceName: String? = nil
    var photoAttribution: String? = nil
    var photoAttributionURI: String? = nil

    var placeID: String { id }
    var restaurantName: String { name }
    var formattedAddress: String { address }
    var userRatingCount: Int? { ratingCount }
    var isSamplePlace: Bool { id.hasPrefix("mock-") }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var priceLabel: String {
        switch priceLevel {
        case "PRICE_LEVEL_FREE": "Free"
        case "PRICE_LEVEL_INEXPENSIVE": "$"
        case "PRICE_LEVEL_MODERATE": "$$"
        case "PRICE_LEVEL_EXPENSIVE": "$$$"
        case "PRICE_LEVEL_VERY_EXPENSIVE", "PRICE_LEVEL_EXTREMELY_EXPENSIVE": "$$$$"
        default: "Price not listed"
        }
    }

    func measured(from origin: CLLocationCoordinate2D) -> PlaceDTO {
        var copy = self
        let placeLocation = CLLocation(latitude: latitude, longitude: longitude)
        let originLocation = CLLocation(latitude: origin.latitude, longitude: origin.longitude)
        copy.distanceKm = originLocation.distance(from: placeLocation) / 1_000
        return copy
    }
}
