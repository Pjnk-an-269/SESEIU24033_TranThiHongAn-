import Foundation
import SwiftData

@Model
final class UserProfile {
    @Attribute(.unique) var id: UUID
    var height: Double
    var weight: Double
    var age: Int
    private var sexValue: String
    private var activityLevelValue: String
    private var goalValue: String
    var dailyCalorieTarget: Double
    var createdAt: Date
    var updatedAt: Date

    var sex: Sex {
        get { Sex(rawValue: sexValue) ?? .female }
        set { sexValue = newValue.rawValue }
    }

    var activityLevel: ActivityLevel {
        get { ActivityLevel(rawValue: activityLevelValue) ?? .sedentary }
        set { activityLevelValue = newValue.rawValue }
    }

    var goal: NutritionGoal {
        get { NutritionGoal(rawValue: goalValue) ?? .eatFreely }
        set { goalValue = newValue.rawValue }
    }

    var hasValidMeasurements: Bool {
        height.isFinite && (80...250).contains(height)
            && weight.isFinite && (25...350).contains(weight)
            && (13...110).contains(age)
            && dailyCalorieTarget.isFinite && dailyCalorieTarget > 0
    }

    init(
        id: UUID = UUID(),
        height: Double,
        weight: Double,
        age: Int,
        sex: Sex,
        activityLevel: ActivityLevel,
        goal: NutritionGoal,
        dailyCalorieTarget: Double,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.height = height
        self.weight = weight
        self.age = age
        sexValue = sex.rawValue
        activityLevelValue = activityLevel.rawValue
        goalValue = goal.rawValue
        self.dailyCalorieTarget = dailyCalorieTarget
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
