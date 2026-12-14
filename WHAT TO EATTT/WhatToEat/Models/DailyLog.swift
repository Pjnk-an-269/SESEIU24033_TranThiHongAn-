import Foundation
import SwiftData

@Model
final class DailyLog {
    @Attribute(.unique) var id: UUID
    var userID: UUID
    var foodID: UUID?
    var confirmationID: UUID?
    var entryToken: UUID?
    var foodName: String
    var calories: Double
    var protein: Double
    var fat: Double
    var carbohydrates: Double
    private var mealTimeValue: String
    var date: Date
    var createdAt: Date

    var mealTime: MealTime {
        get { MealTime(rawValue: mealTimeValue) ?? .snack }
        set { mealTimeValue = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        userID: UUID,
        foodID: UUID? = nil,
        confirmationID: UUID? = nil,
        entryToken: UUID? = nil,
        foodName: String,
        calories: Double,
        protein: Double = 0,
        fat: Double = 0,
        carbohydrates: Double = 0,
        mealTime: MealTime,
        date: Date = .now,
        createdAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.foodID = foodID
        self.confirmationID = confirmationID
        self.entryToken = entryToken
        self.foodName = foodName
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbohydrates = carbohydrates
        mealTimeValue = mealTime.rawValue
        self.date = date
        self.createdAt = createdAt
    }
}
