import Foundation
import SwiftData

private struct FoodSeed: Decodable {
    let seedKey: String
    let name: String
    let category: FoodCategory
    let description: String
    let calories: Double
    let proteinLevel: NutritionLevel
    let fatLevel: NutritionLevel
    let tags: [String]
    let estimatedProtein: Double
    let estimatedFat: Double
    let estimatedCarbs: Double
    let priceLevel: String?
}

enum FoodSeedData {
    static let expectedCatalogSize = 195

    @MainActor
    static func seedIfNeeded(in context: ModelContext, bundle: Bundle = .main) throws {
        guard let url = bundle.url(forResource: "foods", withExtension: "json") else {
            throw FoodSeedError.missingCatalog
        }
        let seeds = try JSONDecoder().decode([FoodSeed].self, from: Data(contentsOf: url))
        try validate(seeds)

        let existingFoods = try context.fetch(FetchDescriptor<Food>())
        var foodsBySeedKey = Dictionary(uniqueKeysWithValues: existingFoods.map { ($0.seedKey, $0) })
        for seed in seeds {
            if let food = foodsBySeedKey[seed.seedKey] {
                // Upsert by stable key so existing installs gain category and description
                // metadata without creating duplicate rows or touching DailyLog snapshots.
                food.name = seed.name
                food.category = seed.category
                food.descriptionText = seed.description
                food.calories = seed.calories
                food.proteinLevel = seed.proteinLevel
                food.fatLevel = seed.fatLevel
                food.tags = seed.tags
                food.estimatedProtein = seed.estimatedProtein
                food.estimatedFat = seed.estimatedFat
                food.estimatedCarbs = seed.estimatedCarbs
                food.priceLevel = seed.priceLevel
            } else {
                let food = Food(
                    seedKey: seed.seedKey,
                    name: seed.name,
                    category: seed.category,
                    descriptionText: seed.description,
                    calories: seed.calories,
                    proteinLevel: seed.proteinLevel,
                    fatLevel: seed.fatLevel,
                    tags: seed.tags,
                    estimatedProtein: seed.estimatedProtein,
                    estimatedFat: seed.estimatedFat,
                    estimatedCarbs: seed.estimatedCarbs,
                    priceLevel: seed.priceLevel
                )
                context.insert(food)
                foodsBySeedKey[seed.seedKey] = food
            }
        }
        try context.save()
    }

    private static func validate(_ seeds: [FoodSeed]) throws {
        let keys = seeds.map(\.seedKey)
        let normalizedNames = seeds.map { normalize($0.name) }
        guard Set(keys).count == seeds.count,
              Set(normalizedNames).count == seeds.count else {
            throw FoodSeedError.duplicateEntries
        }

        guard seeds.allSatisfy({ seed in
            !seed.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !seed.description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && seed.calories.isFinite && seed.calories > 0
                && seed.estimatedProtein.isFinite && seed.estimatedProtein >= 0
                && seed.estimatedFat.isFinite && seed.estimatedFat >= 0
                && seed.estimatedCarbs.isFinite && seed.estimatedCarbs >= 0
                && !seed.tags.isEmpty
        }) else {
            throw FoodSeedError.invalidNutrition
        }
    }

    private static func normalize(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private enum FoodSeedError: LocalizedError {
    case missingCatalog
    case duplicateEntries
    case invalidNutrition

    var errorDescription: String? {
        switch self {
        case .missingCatalog: "The food catalog file is missing from the app bundle."
        case .duplicateEntries: "The food catalog contains duplicate dishes or keys."
        case .invalidNutrition: "One or more catalog entries have invalid nutrition estimates."
        }
    }
}
