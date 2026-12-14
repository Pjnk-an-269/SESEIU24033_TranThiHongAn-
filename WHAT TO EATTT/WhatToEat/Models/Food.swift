import Foundation
import SwiftData

@Model
final class Food {
    @Attribute(.unique) var id: UUID
    @Attribute(.unique) var seedKey: String
    var name: String
    private var categoryValue: String
    var descriptionText: String?
    var calories: Double
    private var proteinLevelValue: String
    private var fatLevelValue: String
    var tags: [String]
    var estimatedProtein: Double
    var estimatedFat: Double
    var estimatedCarbs: Double
    var priceLevel: String?
    var imageName: String?

    var category: FoodCategory {
        get { FoodCategory(persistedValue: categoryValue) }
        set { categoryValue = newValue.rawValue }
    }

    var proteinLevel: NutritionLevel {
        get { NutritionLevel(rawValue: proteinLevelValue) ?? .medium }
        set { proteinLevelValue = newValue.rawValue }
    }

    var fatLevel: NutritionLevel {
        get { NutritionLevel(rawValue: fatLevelValue) ?? .medium }
        set { fatLevelValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        seedKey: String,
        name: String,
        category: FoodCategory,
        descriptionText: String? = nil,
        calories: Double,
        proteinLevel: NutritionLevel,
        fatLevel: NutritionLevel,
        tags: [String],
        estimatedProtein: Double,
        estimatedFat: Double,
        estimatedCarbs: Double,
        priceLevel: String? = nil,
        imageName: String? = nil
    ) {
        self.id = id
        self.seedKey = seedKey
        self.name = name
        categoryValue = category.rawValue
        self.descriptionText = descriptionText
        self.calories = calories
        proteinLevelValue = proteinLevel.rawValue
        fatLevelValue = fatLevel.rawValue
        self.tags = tags
        self.estimatedProtein = estimatedProtein
        self.estimatedFat = estimatedFat
        self.estimatedCarbs = estimatedCarbs
        self.priceLevel = priceLevel
        self.imageName = imageName
    }
}
