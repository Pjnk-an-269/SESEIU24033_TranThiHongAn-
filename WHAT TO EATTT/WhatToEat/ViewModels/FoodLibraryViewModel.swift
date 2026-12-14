import Foundation
import Observation

@MainActor
@Observable
final class FoodLibraryViewModel {
    var searchText = ""
    var selectedCategory: FoodCategory?
    var selectedTag: String?
    var minimumCalories = 0.0
    var maximumCalories = 1_600.0
    var vegetarianOnly = false

    func filteredFoods(from foods: [Food]) -> [Food] {
        let query = normalize(searchText)
        return foods.filter { food in
            let matchesQuery = query.isEmpty
                || normalize(food.name).contains(query)
                || normalize(food.descriptionText ?? "").contains(query)
            let matchesCategory = selectedCategory == nil || food.category == selectedCategory
            let matchesTag = selectedTag == nil || food.tags.contains { $0.localizedCaseInsensitiveCompare(selectedTag ?? "") == .orderedSame }
            let matchesCalories = food.calories >= minimumCalories && food.calories <= maximumCalories
            let matchesVegetarian = !vegetarianOnly || food.tags.contains { $0.localizedCaseInsensitiveCompare("Vegetarian") == .orderedSame }
            return matchesQuery && matchesCategory && matchesTag && matchesCalories && matchesVegetarian
        }
    }

    func availableTags(from foods: [Food]) -> [String] {
        Array(Set(foods.flatMap(\.tags))).sorted {
            $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
        }
    }

    func updateMinimumCalories(_ value: Double) {
        minimumCalories = min(max(0, value), maximumCalories)
    }

    func updateMaximumCalories(_ value: Double) {
        maximumCalories = max(minimumCalories, value)
    }

    private func normalize(_ value: String) -> String {
        value.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
