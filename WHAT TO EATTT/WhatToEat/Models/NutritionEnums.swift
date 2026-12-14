import Foundation

enum FoodCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case vietnameseRice
    case vietnameseNoodleSoup
    case vietnameseNoodleDry
    case vietnameseStreetFood
    case vietnameseVegetarian
    case international
    case fastFood
    case drinksDesserts
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vietnameseRice: "Vietnamese Rice Dishes"
        case .vietnameseNoodleSoup: "Vietnamese Noodle Soups"
        case .vietnameseNoodleDry: "Vietnamese Dry Noodles"
        case .vietnameseStreetFood: "Vietnamese Street Food & Snacks"
        case .vietnameseVegetarian: "Vietnamese Vegetarian"
        case .international: "International"
        case .fastFood: "Fast Food"
        case .drinksDesserts: "Drinks & Desserts"
        case .other: "Other"
        }
    }

    /// Maps category strings persisted by earlier WhatToEat versions to the expanded catalog.
    init(persistedValue: String) {
        if let value = Self(rawValue: persistedValue) {
            self = value
            return
        }
        switch persistedValue {
        case "dryDish": self = .vietnameseRice
        case "soup": self = .vietnameseNoodleSoup
        case "snack": self = .vietnameseStreetFood
        case "drink": self = .drinksDesserts
        case "fastFood": self = .fastFood
        default: self = .other
        }
    }
}

enum NutritionLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case low
    case medium
    case high

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum MealTime: String, CaseIterable, Codable, Identifiable, Sendable {
    case breakfast
    case lunch
    case dinner
    case snack

    var id: String { rawValue }

    var title: String {
        self == .snack ? "Snacks" : rawValue.capitalized
    }

    static func suggested(for date: Date = .now, calendar: Calendar = .current) -> MealTime {
        switch calendar.component(.hour, from: date) {
        case 5..<11: .breakfast
        case 11..<15: .lunch
        case 17..<22: .dinner
        default: .snack
        }
    }
}

enum Sex: String, CaseIterable, Codable, Identifiable, Sendable {
    case female
    case male

    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

enum ActivityLevel: String, CaseIterable, Codable, Identifiable, Sendable {
    case sedentary
    case lightlyActive
    case moderatelyActive
    case veryActive

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sedentary: "Sedentary"
        case .lightlyActive: "Lightly active"
        case .moderatelyActive: "Moderately active"
        case .veryActive: "Very active"
        }
    }

    var multiplier: Double {
        switch self {
        case .sedentary: 1.2
        case .lightlyActive: 1.375
        case .moderatelyActive: 1.55
        case .veryActive: 1.725
        }
    }
}

enum NutritionGoal: String, CaseIterable, Codable, Identifiable, Sendable {
    case loseWeight
    case maintainWeight
    case buildMuscle
    case eatFreely

    var id: String { rawValue }

    var title: String {
        switch self {
        case .loseWeight: "Lose weight"
        case .maintainWeight: "Maintain weight"
        case .buildMuscle: "Build muscle"
        case .eatFreely: "Eat freely"
        }
    }

    var recommendationDescription: String {
        switch self {
        case .loseWeight: "your weight goal"
        case .maintainWeight: "maintaining your current weight"
        case .buildMuscle: "supporting muscle growth"
        case .eatFreely: "enjoying food flexibly"
        }
    }
}
