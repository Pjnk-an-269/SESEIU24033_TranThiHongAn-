import Foundation

enum BudgetRange: String, CaseIterable, Identifiable, Codable {
    case budget
    case moderate
    case premium

    var id: String { rawValue }

    var title: String {
        switch self {
        case .budget: "Budget (< $3)"
        case .moderate: "Moderate ($3–$6)"
        case .premium: "Premium (> $6)"
        }
    }

    var priceLevels: [String] {
        switch self {
        case .budget: ["PRICE_LEVEL_INEXPENSIVE"]
        case .moderate: ["PRICE_LEVEL_INEXPENSIVE", "PRICE_LEVEL_MODERATE"]
        case .premium: ["PRICE_LEVEL_MODERATE", "PRICE_LEVEL_EXPENSIVE"]
        }
    }
}

enum FoodType: String, CaseIterable, Identifiable, Codable {
    case all
    case dryDishes
    case soupAndBroth
    case snacksAndDrinks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .dryDishes: "Dry Dishes"
        case .soupAndBroth: "Soup & Broth"
        case .snacksAndDrinks: "Snacks & Drinks"
        }
    }

    var keywords: [String] {
        switch self {
        case .all: ["rice", "noodles", "pho", "banh mi", "pasta"]
        case .dryDishes: ["broken rice", "fried chicken", "mixed noodles", "banh mi", "grilled pork"]
        case .soupAndBroth: ["pho", "beef noodle soup", "ramen", "spicy noodles", "hotpot"]
        case .snacksAndDrinks: ["milk tea", "matcha", "street snacks", "coffee", "dessert"]
        }
    }

    var searchDescription: String {
        "restaurants serving " + keywords.joined(separator: ", ")
    }
}

struct FoodFilter: Hashable {
    var budget: BudgetRange = .moderate
    var foodType: FoodType = .all
    var radiusKm: Double = 5
    var openNow = false

    var priceLevels: [String] { budget.priceLevels }
}

struct FoodSearchRequest: Hashable, Identifiable {
    var filter: FoodFilter
    var dish: String?

    var id: String {
        "\(filter.foodType.rawValue)-\(dish ?? "all")-\(filter.budget.rawValue)-\(filter.radiusKm)-\(filter.openNow)"
    }

    var textQuery: String {
        if let dish, !dish.isEmpty {
            return "restaurants serving \(dish) near me"
        }
        return filter.foodType.searchDescription
    }
}
