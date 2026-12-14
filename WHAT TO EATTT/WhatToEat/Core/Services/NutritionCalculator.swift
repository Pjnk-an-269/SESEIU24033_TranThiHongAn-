import Foundation

struct DailyNutritionSummary: Equatable {
    var calories: Double = 0
    var protein: Double = 0
    var fat: Double = 0
    var carbohydrates: Double = 0
    var remainingCalories: Double = 0
    var calorieProgress: Double = 0
    var mealCount: Int = 0
    var hasHighFatMeal: Bool = false
    var previousMealNames: [String] = []
}

struct TDEEPolicy: Sendable {
    var weightLossAdjustment = -500.0
    var muscleGainAdjustment = 300.0
    var maintenanceAdjustment = 0.0
    var minimumDailyTarget = 1_000.0

    func adjustment(for goal: NutritionGoal) -> Double {
        switch goal {
        case .loseWeight: weightLossAdjustment
        case .buildMuscle: muscleGainAdjustment
        case .maintainWeight, .eatFreely: maintenanceAdjustment
        }
    }
}

enum NutritionCalculator {
    static let highFatMealThresholdGrams = 20.0
    /// Mifflin–St Jeor BMR multiplied by the activity factor and the goal adjustment.
    /// The result is an estimate for meal-planning context, not medical advice.
    static func dailyTarget(for profile: UserProfile, policy: TDEEPolicy = TDEEPolicy()) -> Double {
        dailyTarget(
            height: profile.height,
            weight: profile.weight,
            age: profile.age,
            sex: profile.sex,
            activityLevel: profile.activityLevel,
            goal: profile.goal,
            policy: policy
        )
    }

    static func dailyTarget(
        height: Double,
        weight: Double,
        age: Int,
        sex: Sex,
        activityLevel: ActivityLevel,
        goal: NutritionGoal,
        policy: TDEEPolicy = TDEEPolicy()
    ) -> Double {
        let sexAdjustment = sex == .male ? 5.0 : -161.0
        let bmr = (10 * weight) + (6.25 * height) - (5 * Double(age)) + sexAdjustment
        let maintenance = bmr * activityLevel.multiplier
        let adjusted = maintenance + policy.adjustment(for: goal)
        return max(policy.minimumDailyTarget, (adjusted / 50).rounded() * 50)
    }

    static func summary(
        logs: [DailyLog],
        profile: UserProfile?,
        for day: Date = .now,
        calendar: Calendar = .current,
        highFatMealThresholdGrams: Double = NutritionCalculator.highFatMealThresholdGrams
    ) -> DailyNutritionSummary {
        guard let profile, profile.hasValidMeasurements else { return DailyNutritionSummary() }

        let dayLogs = logs
            .filter { $0.userID == profile.id && calendar.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.date < $1.date }
        let calories = dayLogs.reduce(0) { $0 + max(0, $1.calories) }
        let target = profile.dailyCalorieTarget

        return DailyNutritionSummary(
            calories: calories,
            protein: dayLogs.reduce(0) { $0 + max(0, $1.protein) },
            fat: dayLogs.reduce(0) { $0 + max(0, $1.fat) },
            carbohydrates: dayLogs.reduce(0) { $0 + max(0, $1.carbohydrates) },
            remainingCalories: target - calories,
            calorieProgress: target > 0 ? calories / target : 0,
            mealCount: dayLogs.count,
            hasHighFatMeal: dayLogs.contains { $0.fat >= highFatMealThresholdGrams },
            previousMealNames: dayLogs.map(\.foodName)
        )
    }

    static func caloriesText(_ calories: Double) -> String {
        "\(Int(calories.rounded())) kcal"
    }
}
