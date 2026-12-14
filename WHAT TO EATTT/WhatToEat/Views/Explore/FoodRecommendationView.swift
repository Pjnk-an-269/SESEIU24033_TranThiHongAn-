import SwiftData
import SwiftUI

@MainActor
struct FoodRecommendationView: View {
    let recommendation: FoodRecommendation
    let profile: UserProfile
    let filter: FoodFilter
    let onFindRestaurants: (FoodSearchRequest, UUID) -> Void

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DailyLog.date, order: .reverse) private var dailyLogs: [DailyLog]
    @Bindable var nutritionViewModel: NutritionViewModel

    @State private var mealTime = MealTime.suggested()
    @State private var didJustConfirm = false
    @State private var errorMessage: String?
    @State private var isShowingError = false

    init(
        recommendation: FoodRecommendation,
        profile: UserProfile,
        filter: FoodFilter,
        nutritionViewModel: NutritionViewModel,
        onFindRestaurants: @escaping (FoodSearchRequest, UUID) -> Void
    ) {
        self.recommendation = recommendation
        self.profile = profile
        self.filter = filter
        self.nutritionViewModel = nutritionViewModel
        self.onFindRestaurants = onFindRestaurants
    }

    private var summary: DailyNutritionSummary {
        NutritionCalculator.summary(logs: dailyLogs, profile: profile)
    }

    private var isConfirmed: Bool {
        didJustConfirm || dailyLogs.contains { $0.confirmationID == recommendation.id }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                headline
                nutritionCard
                explanationCard
                confirmationCard
                Button {
                    onFindRestaurants(
                        FoodSearchRequest(filter: filter, dish: recommendation.food.name),
                        recommendation.id
                    )
                } label: {
                    Label("Find nearby restaurants", systemImage: "map")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
            .padding(18)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Your recommendation")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await nutritionViewModel.loadExplanation(
                for: recommendation,
                profile: profile,
                summary: summary,
                todayLogs: dailyLogs
            )
        }
        .alert("Couldn't record this meal", isPresented: $isShowingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(recommendation.food.name)
                .font(.largeTitle.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
            Text(recommendation.reason)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !recommendation.food.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(recommendation.food.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption.weight(.medium))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.orange.opacity(0.12), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var nutritionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Estimated nutrition")
                    .font(.headline)
                Spacer()
                Text("\(Int(recommendation.food.calories.rounded())) kcal")
                    .font(.title3.weight(.bold).monospacedDigit())
            }
            HStack(spacing: 0) {
                nutritionValue("Protein", grams: recommendation.food.estimatedProtein, level: recommendation.food.proteinLevel)
                Spacer(minLength: 6)
                nutritionValue("Fat", grams: recommendation.food.estimatedFat, level: recommendation.food.fatLevel)
                Spacer(minLength: 6)
                nutritionValue("Carbs", grams: recommendation.food.estimatedCarbs, level: nil)
            }
            Text("Nutrition values are approximate and may vary by portion and preparation.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private var explanationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Why this could fit")
                .font(.headline)
            switch nutritionViewModel.explanations[recommendation.id] {
            case .loading:
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Preparing a meal note…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            case let .ready(text, usedFallback):
                Text(text)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
                if usedFallback {
                    Text("A local explanation is shown. The recommendation works without an AI connection.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            case nil:
                Text(recommendation.reason)
                    .font(.subheadline)
            }
            Text("Only meal names and nutrition estimates are used for an optional explanation; profile identifiers and personal details are not sent.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var confirmationCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Log this only if you eat it")
                .font(.headline)
            Picker("Meal time", selection: $mealTime) {
                ForEach(MealTime.allCases) { time in
                    Text(time.title).tag(time)
                }
            }
            .pickerStyle(.menu)

            Button(action: confirmMeal) {
                Label(isConfirmed ? "Meal confirmed" : "Confirm This Meal", systemImage: isConfirmed ? "checkmark.circle.fill" : "plus.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(isConfirmed || nutritionViewModel.isConfirmingRecommendation)

            if isConfirmed {
                Text("This meal is in your daily nutrition log. You can edit or remove it from My Nutrition.")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func nutritionValue(_ title: String, grams: Double, level: NutritionLevel?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(Int(grams.rounded())) g")
                .font(.subheadline.weight(.semibold).monospacedDigit())
            if let level {
                Text(level.title)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func confirmMeal() {
        do {
            try nutritionViewModel.confirmMeal(
                recommendation,
                profile: profile,
                mealTime: mealTime,
                in: modelContext
            )
            didJustConfirm = true
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }
}
