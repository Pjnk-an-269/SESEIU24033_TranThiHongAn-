import SwiftData
import SwiftUI

@MainActor
struct FoodLibraryView: View {
    let onFindRestaurants: (Food) -> Void

    @Query(sort: \Food.name) private var foods: [Food]
    @State private var viewModel = FoodLibraryViewModel()

    private var results: [Food] { viewModel.filteredFoods(from: foods) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    filters
                } header: {
                    Text("Filter dishes")
                } footer: {
                    Text("Nutrition information is an approximate estimate for a typical serving.")
                }

                Section("\(results.count) foods") {
                    if results.isEmpty {
                        ContentUnavailableView.search(text: viewModel.searchText)
                    } else {
                        ForEach(results) { food in
                            FoodLibraryRow(food: food) {
                                onFindRestaurants(food)
                            }
                            .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                        }
                    }
                }
            }
            .navigationTitle("Food library")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $viewModel.searchText, prompt: "Search dishes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset filters", action: resetFilters)
                        .font(.subheadline)
                }
            }
        }
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 14) {
            Picker("Category", selection: $viewModel.selectedCategory) {
                Text("All categories").tag(FoodCategory?.none)
                ForEach(FoodCategory.allCases) { category in
                    Text(category.title).tag(Optional(category))
                }
            }

            Picker("Nutrition tag", selection: $viewModel.selectedTag) {
                Text("All tags").tag(String?.none)
                ForEach(viewModel.availableTags(from: foods), id: \.self) { tag in
                    Text(tag).tag(Optional(tag))
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Minimum calories")
                    Spacer()
                    Text("\(Int(viewModel.minimumCalories)) kcal")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Slider(value: Binding(
                    get: { viewModel.minimumCalories },
                    set: { viewModel.updateMinimumCalories($0) }
                ), in: 0...1_600, step: 50)
                .accessibilityLabel("Minimum calories")

                HStack {
                    Text("Maximum calories")
                    Spacer()
                    Text("\(Int(viewModel.maximumCalories)) kcal")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Slider(value: Binding(
                    get: { viewModel.maximumCalories },
                    set: { viewModel.updateMaximumCalories($0) }
                ), in: 0...1_600, step: 50)
                .accessibilityLabel("Maximum calories")
            }
            .font(.caption)

            Toggle("Vegetarian only", isOn: $viewModel.vegetarianOnly)
        }
        .padding(.vertical, 4)
    }

    private func resetFilters() {
        viewModel.searchText = ""
        viewModel.selectedCategory = nil
        viewModel.selectedTag = nil
        viewModel.minimumCalories = 0
        viewModel.maximumCalories = 1_600
        viewModel.vegetarianOnly = false
    }
}

private struct FoodLibraryRow: View {
    let food: Food
    let onFindRestaurants: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(food.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(food.category.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Button(action: onFindRestaurants) {
                    Label("Find places", systemImage: "map")
                        .labelStyle(.iconOnly)
                        .font(.body.weight(.semibold))
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Find places serving \(food.name)")
            }

            Text("\(Int(food.calories.rounded())) kcal · P \(Int(food.estimatedProtein.rounded())) g · F \(Int(food.estimatedFat.rounded())) g · C \(Int(food.estimatedCarbs.rounded())) g")
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(.secondary)

            Text(food.descriptionText ?? "Nutrition and portion sizes vary by recipe and restaurant.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if !food.tags.isEmpty {
                Text(food.tags.joined(separator: " · "))
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 3)
    }
}
