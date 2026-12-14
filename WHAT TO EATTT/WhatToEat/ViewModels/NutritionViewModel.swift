import Foundation
import Observation
import SwiftData

enum NutritionExplanationState {
    case loading
    case ready(text: String, usedFallback: Bool)
}

@MainActor
@Observable
final class NutritionViewModel {
    private(set) var explanations: [UUID: NutritionExplanationState] = [:]
    private(set) var isConfirmingRecommendation = false

    @ObservationIgnored private let assistant: AINutritionAssistant

    init(assistant: AINutritionAssistant = AINutritionAssistant()) {
        self.assistant = assistant
    }

    func loadExplanation(
        for recommendation: FoodRecommendation,
        profile: UserProfile,
        summary: DailyNutritionSummary,
        todayLogs: [DailyLog],
        now: Date = .now,
        calendar: Calendar = .current
    ) async {
        guard explanations[recommendation.id] == nil else { return }
        explanations[recommendation.id] = .loading

        let previousMeals = todayLogs
            .filter { $0.userID == profile.id && calendar.isDate($0.date, inSameDayAs: now) }
            .sorted { $0.date < $1.date }
            .map { PreviousMealSummary(name: $0.foodName, calories: $0.calories, fat: $0.fat) }
        let input = AINutritionContext(
            foodName: recommendation.food.name,
            calories: recommendation.food.calories,
            protein: recommendation.food.estimatedProtein,
            fat: recommendation.food.estimatedFat,
            carbohydrates: recommendation.food.estimatedCarbs,
            nutritionTags: recommendation.food.tags,
            dailyTarget: profile.dailyCalorieTarget,
            caloriesConsumed: summary.calories,
            remainingCalories: summary.remainingCalories,
            goal: profile.goal,
            previousMeals: previousMeals
        )
        let explanation = await assistant.explain(input)
        explanations[recommendation.id] = .ready(text: explanation.text, usedFallback: explanation.usedFallback)
    }

    /// Uses a stable recommendation token so repeated taps cannot create duplicate logs.
    @discardableResult
    func confirmMeal(
        _ recommendation: FoodRecommendation,
        profile: UserProfile,
        mealTime: MealTime,
        in context: ModelContext,
        at date: Date = .now
    ) throws -> DailyLog {
        isConfirmingRecommendation = true
        defer { isConfirmingRecommendation = false }

        let existingLogs = try context.fetch(FetchDescriptor<DailyLog>())
        if let existing = existingLogs.first(where: { $0.confirmationID == recommendation.id }) {
            return existing
        }

        let log = DailyLog(
            userID: profile.id,
            foodID: recommendation.food.id,
            confirmationID: recommendation.id,
            foodName: recommendation.food.name,
            calories: recommendation.food.calories,
            protein: recommendation.food.estimatedProtein,
            fat: recommendation.food.estimatedFat,
            carbohydrates: recommendation.food.estimatedCarbs,
            mealTime: mealTime,
            date: date
        )
        context.insert(log)
        try context.save()
        return log
    }
}
