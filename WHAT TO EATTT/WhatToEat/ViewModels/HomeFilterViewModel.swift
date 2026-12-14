import Foundation
import Observation

@MainActor
@Observable
final class HomeFilterViewModel {
    var filter = FoodFilter()
    let locationManager = LocationManager.shared
    let nutritionViewModel = NutritionViewModel()

    private(set) var recommendations: [UUID: FoodRecommendation] = [:]
    private var recentFoodIDs: [UUID] = []

    @ObservationIgnored private let recommendationEngine = SmartFoodRecommendationEngine()

    func makeSearchRequest(for dish: String? = nil) -> FoodSearchRequest {
        FoodSearchRequest(filter: filter, dish: dish)
    }

    func makeRecommendation(foods: [Food], profile: UserProfile?, logs: [DailyLog], now: Date = .now) -> FoodRecommendation? {
        guard let profile, profile.hasValidMeasurements else { return nil }
        guard let recommendation = recommendationEngine.smartRandom(
            filter: filter,
            profile: profile,
            todayLogs: logs,
            foods: foods,
            excluding: Set(recentFoodIDs),
            now: now
        ) else { return nil }

        recommendations[recommendation.id] = recommendation
        recentFoodIDs.insert(recommendation.food.id, at: 0)
        recentFoodIDs = Array(recentFoodIDs.prefix(recommendationEngine.recentRecommendationCount))
        return recommendation
    }

    func recommendation(for id: UUID) -> FoodRecommendation? {
        recommendations[id]
    }
}

enum HomeRoute: Hashable {
    case recommendation(UUID)
    case places(FoodSearchRequest, recommendationID: UUID?)
}
