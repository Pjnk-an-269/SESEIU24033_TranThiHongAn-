import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class UserProfileViewModel {
    var heightText: String
    var weightText: String
    var ageText: String
    var sex: Sex
    var activityLevel: ActivityLevel
    var goal: NutritionGoal
    private(set) var errorMessage: String?

    init(profile: UserProfile? = nil) {
        heightText = profile.map { Self.numberText($0.height) } ?? ""
        weightText = profile.map { Self.numberText($0.weight) } ?? ""
        ageText = profile.map { String($0.age) } ?? ""
        sex = profile?.sex ?? .female
        activityLevel = profile?.activityLevel ?? .sedentary
        goal = profile?.goal ?? .eatFreely
    }

    var estimatedDailyTarget: Double? {
        guard let height = Double(heightText), let weight = Double(weightText), let age = Int(ageText),
              isValid(height: height, weight: weight, age: age) else { return nil }
        return NutritionCalculator.dailyTarget(
            height: height,
            weight: weight,
            age: age,
            sex: sex,
            activityLevel: activityLevel,
            goal: goal
        )
    }

    @discardableResult
    func save(in context: ModelContext, updating profile: UserProfile? = nil) -> Bool {
        guard let height = Double(heightText), let weight = Double(weightText), let age = Int(ageText),
              isValid(height: height, weight: weight, age: age) else {
            errorMessage = "Enter a height from 80 to 250 cm, a weight from 25 to 350 kg, and an age from 13 to 110."
            return false
        }

        let target = NutritionCalculator.dailyTarget(
            height: height,
            weight: weight,
            age: age,
            sex: sex,
            activityLevel: activityLevel,
            goal: goal
        )
        if let profile {
            profile.height = height
            profile.weight = weight
            profile.age = age
            profile.sex = sex
            profile.activityLevel = activityLevel
            profile.goal = goal
            profile.dailyCalorieTarget = target
            profile.updatedAt = .now
        } else {
            context.insert(UserProfile(
                height: height,
                weight: weight,
                age: age,
                sex: sex,
                activityLevel: activityLevel,
                goal: goal,
                dailyCalorieTarget: target
            ))
        }

        do {
            try context.save()
            errorMessage = nil
            return true
        } catch {
            errorMessage = "Your profile couldn't be saved. \(error.localizedDescription)"
            return false
        }
    }

    private func isValid(height: Double, weight: Double, age: Int) -> Bool {
        height.isFinite && (80...250).contains(height)
            && weight.isFinite && (25...350).contains(weight)
            && (13...110).contains(age)
    }

    private static func numberText(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(value)
    }
}
