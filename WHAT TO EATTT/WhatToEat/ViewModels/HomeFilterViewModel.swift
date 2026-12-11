import Foundation
import Observation

@MainActor
@Observable
final class HomeFilterViewModel {
    var filter = FoodFilter()
    let locationManager = LocationManager.shared

    func makeSearchRequest(for dish: String? = nil) -> FoodSearchRequest {
        FoodSearchRequest(filter: filter, dish: dish)
    }

    func randomDish() -> String {
        filter.foodType.keywords.randomElement() ?? "pho"
    }
}
