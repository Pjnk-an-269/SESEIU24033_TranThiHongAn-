import Foundation

private struct ScoredFood {
    let food: Food
    let score: Double
}

struct FoodRecommendation: Identifiable {
    let id: UUID
    let food: Food
    let reason: String
    let nutritionSummary: String
    let createdAt: Date
}

struct RecommendationPolicy {
    /// Initial configurable business threshold for the lower-intake recommendation scenario.
    var lowIntakeProgressThreshold = 0.60
    var highFatMealThresholdGrams = NutritionCalculator.highFatMealThresholdGrams
    var recentRecommendationCount = 6
}

struct SmartFoodRecommendationEngine {
    let policy: RecommendationPolicy

    init(policy: RecommendationPolicy = RecommendationPolicy()) {
        self.policy = policy
    }

    var recentRecommendationCount: Int { policy.recentRecommendationCount }

    func smartRandom(
        selectedCategory: FoodCategory? = nil,
        filter: FoodFilter,
        profile: UserProfile,
        todayLogs: [DailyLog],
        foods: [Food],
        excluding recentlyRecommendedIDs: Set<UUID> = [],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> FoodRecommendation? {
        let summary = NutritionCalculator.summary(
            logs: todayLogs,
            profile: profile,
            for: now,
            calendar: calendar,
            highFatMealThresholdGrams: policy.highFatMealThresholdGrams
        )
        let matchesPreference: (Food) -> Bool = { food in
            if let selectedCategory {
                return food.category == selectedCategory
            }
            return matchesFoodType(food, filter.foodType)
        }

        var candidates = foods.filter(matchesPreference)
        candidates = candidates.filter { food in
            guard let price = food.priceLevel else { return true }
            return filter.priceLevels.contains(price)
        }

        if candidates.isEmpty {
            // Relax the budget first and preserve the food-type/category preference.
            candidates = foods.filter(matchesPreference)
        }
        if candidates.isEmpty, let selectedCategory {
            candidates = foods.filter { matchesFoodType($0, filter.foodType) }
            if candidates.isEmpty {
                candidates = foods.filter { $0.category == selectedCategory }
            }
        }
        if candidates.isEmpty {
            candidates = foods
        }
        guard !candidates.isEmpty else { return nil }

        let notRecentlyRecommended = candidates.filter { !recentlyRecommendedIDs.contains($0.id) }
        if !notRecentlyRecommended.isEmpty {
            candidates = notRecentlyRecommended
        }

        let scored = candidates.map { food in
            ScoredFood(food: food, score: score(food, profile: profile, summary: summary))
        }
        let highestScore = scored.map(\.score).max() ?? 0
        let suitableChoices = scored.filter { $0.score >= highestScore - 12 }
        guard let selected = suitableChoices.randomElement()?.food ?? scored.randomElement()?.food else { return nil }

        return FoodRecommendation(
            id: UUID(),
            food: selected,
            reason: reason(for: selected, profile: profile, summary: summary),
            nutritionSummary: "Estimated \(Int(selected.calories.rounded())) kcal · \(Int(selected.estimatedProtein.rounded())) g protein · \(Int(selected.estimatedFat.rounded())) g fat · \(Int(selected.estimatedCarbs.rounded())) g carbs",
            createdAt: now
        )
    }

    private func score(_ food: Food, profile: UserProfile, summary: DailyNutritionSummary) -> Double {
        let target = max(profile.dailyCalorieTarget, 1)
        let progress = summary.calories / target
        var score = 50.0
        let tags = Set(food.tags.map { $0.lowercased() })

        if progress < policy.lowIntakeProgressThreshold {
            let desiredCalories = target * 0.30
            score += max(-20, 20 - abs(food.calories - desiredCalories) / max(desiredCalories, 1) * 10)
            if food.proteinLevel == .high { score += 8 }
            if food.tags.contains(where: { ["balanced", "lean protein"].contains($0.lowercased()) }) { score += 5 }
        } else if progress <= 1.0 {
            let remaining = max(summary.remainingCalories, 0)
            let desiredCalories = min(max(remaining * 0.8, 300), 700)
            score += max(-25, 22 - abs(food.calories - desiredCalories) / max(desiredCalories, 1) * 12)
            if food.fatLevel == .low { score += 7 }
            if tags.contains("vegetables") || tags.contains("balanced") { score += 6 }
            if food.proteinLevel == .high || tags.contains("lean protein") { score += 5 }
        } else {
            score += max(-25, 30 - food.calories / 25)
            if food.fatLevel == .low { score += 12 }
            if tags.contains("light") || tags.contains("vegetables") { score += 12 }
            if tags.contains("lean protein") || food.proteinLevel == .high { score += 7 }
            if food.fatLevel == .high { score -= 5 }
        }

        if summary.hasHighFatMeal {
            if tags.contains("light") { score += 12 }
            if tags.contains("vegetables") { score += 10 }
            if tags.contains("low fat") || food.fatLevel == .low { score += 10 }
            if tags.contains("lean protein") { score += 8 }
        }
        if profile.goal == .buildMuscle, food.proteinLevel == .high { score += 5 }
        if profile.goal == .eatFreely { score += 1 }
        return score
    }

    private func reason(for food: Food, profile: UserProfile, summary: DailyNutritionSummary) -> String {
        if summary.hasHighFatMeal {
            return "You had a higher-fat meal today. \(food.name) is a lighter choice with a different nutritional balance."
        }
        if summary.calorieProgress > 1 {
            return "You’re above your estimated calorie target today. \(food.name) is a lighter option, while all foods can still fit into a flexible routine."
        }
        if summary.calorieProgress >= 0.60 {
            return "Considering what you’ve eaten and your goal of \(profile.goal.recommendationDescription), \(food.name) is a balanced next choice."
        }
        return "You have room for a satisfying meal today. \(food.name) offers a useful mix of energy and nutrients."
    }

    private func matchesFoodType(_ food: Food, _ foodType: FoodType) -> Bool {
        let tags = Set(food.tags.map { $0.lowercased() })
        switch foodType {
        case .all:
            return true
        case .dryDishes:
            return [.vietnameseRice, .vietnameseNoodleDry, .vietnameseStreetFood, .fastFood].contains(food.category)
                || tags.contains("fried")
        case .soupAndBroth:
            return food.category == .vietnameseNoodleSoup || tags.contains("soup")
        case .snacksAndDrinks:
            return food.category == .vietnameseStreetFood || food.category == .drinksDesserts
                || tags.contains("snack") || tags.contains("drink")
        }
    }
}
