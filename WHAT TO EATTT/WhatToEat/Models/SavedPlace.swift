import Foundation
import SwiftData

@Model
final class SavedPlace {
    @Attribute(.unique) var placeID: String
    var name: String
    var address: String
    var latitude: Double
    var longitude: Double
    var rating: Double?
    var ratingCount: Int?
    var priceLevel: String?
    var notes: String
    var savedAt: Date
    var lastVisitedAt: Date?

    init(place: PlaceDTO, notes: String = "", savedAt: Date = .now, lastVisitedAt: Date? = nil) {
        placeID = place.id
        name = place.name
        address = place.address
        latitude = place.latitude
        longitude = place.longitude
        rating = place.rating
        ratingCount = place.ratingCount
        priceLevel = place.priceLevel
        self.notes = notes
        self.savedAt = savedAt
        self.lastVisitedAt = lastVisitedAt
    }

    var placeDTO: PlaceDTO {
        PlaceDTO(
            id: placeID,
            name: name,
            address: address,
            latitude: latitude,
            longitude: longitude,
            rating: rating,
            ratingCount: ratingCount,
            priceLevel: priceLevel,
            isOpenNow: nil,
            distanceKm: -1
        )
    }
}
