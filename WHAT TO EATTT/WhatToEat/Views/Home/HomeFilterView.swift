import SwiftData
import SwiftUI

private enum HomeSheet: Identifiable {
    case wheel(FoodRecommendation)
    case externalMeal
    case profile
    case foodLibrary

    var id: String {
        switch self {
        case let .wheel(recommendation): "wheel-\(recommendation.id.uuidString)"
        case .externalMeal: "external-meal"
        case .profile: "profile"
        case .foodLibrary: "food-library"
        }
    }
}

@MainActor
struct HomeFilterView: View {
    @Query(sort: \Food.name) private var foods: [Food]
    @Query(sort: \DailyLog.date, order: .reverse) private var dailyLogs: [DailyLog]
    @Query private var profiles: [UserProfile]

    @State private var viewModel = HomeFilterViewModel()
    @State private var path: [HomeRoute] = []
    @State private var activeSheet: HomeSheet?
    @State private var pendingRoute: HomeRoute?
    @State private var errorMessage: String?
    @State private var isShowingError = false

    private var profile: UserProfile? {
        profiles.first(where: \.hasValidMeasurements) ?? profiles.first
    }

    private var todaySummary: DailyNutritionSummary {
        NutritionCalculator.summary(logs: dailyLogs, profile: profile)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 18) {
                    NutritionProgressView(
                        summary: todaySummary,
                        dailyTarget: profile?.dailyCalorieTarget ?? 0
                    )
                    introduction
                    filterCard
                    actionButtons
                    locationStatus
                }
                .padding()
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("What to eat?")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        activeSheet = .foodLibrary
                    } label: {
                        Image(systemName: "book.closed")
                    }
                    .accessibilityLabel("Search food library")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        activeSheet = .profile
                    } label: {
                        Image(systemName: "person.crop.circle")
                    }
                    .accessibilityLabel("Edit nutrition profile")
                }
            }
            .navigationDestination(for: HomeRoute.self) { route in
                destination(for: route)
            }
            .sheet(item: $activeSheet, onDismiss: completePendingRoute) { sheet in
                sheetContent(for: sheet)
            }
            .alert("Couldn't create a recommendation", isPresented: $isShowingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "Please try again.")
            }
            .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
                guard activeSheet == nil else { return }
                showSurpriseRecommendation()
            }
        }
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("A good meal is close by.")
                .font(.title2.weight(.bold))
            Text("Choose what sounds good, then find a nearby place.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 2)
    }

    private var filterCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 9) {
                Text("Budget")
                    .font(.headline)
                Picker("Budget", selection: $viewModel.filter.budget) {
                    ForEach(BudgetRange.allCases) { budget in
                        Text(budget.title).tag(budget)
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }

            VStack(alignment: .leading, spacing: 9) {
                Text("Food type")
                    .font(.headline)
                Picker("Food type", selection: $viewModel.filter.foodType) {
                    ForEach(FoodType.allCases) { foodType in
                        Text(foodType.title).tag(foodType)
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Distance")
                        .font(.headline)
                    Spacer()
                    Text("\(Int(viewModel.filter.radiusKm)) km")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: $viewModel.filter.radiusKm, in: 1...10, step: 1)
                    .accessibilityLabel("Search radius")
                    .accessibilityValue("\(Int(viewModel.filter.radiusKm)) kilometers")
                HStack {
                    Text("1 km")
                    Spacer()
                    Text("10 km")
                }
                .font(.caption)
                .foregroundStyle(.tertiary)
            }

            Toggle(isOn: $viewModel.filter.openNow) {
                Label("Open now", systemImage: "clock")
                    .font(.headline)
            }
            .tint(.green)
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                path.append(.places(viewModel.makeSearchRequest(), recommendationID: nil))
            } label: {
                Label("Find nearby places", systemImage: "map")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            HStack(spacing: 10) {
                Button(action: showSurpriseRecommendation) {
                    Label("Surprise me", systemImage: "shuffle")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    activeSheet = .externalMeal
                } label: {
                    Label("Add External Meal", systemImage: "plus")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }
        }
    }

    private var locationStatus: some View {
        Label(
            viewModel.locationManager.statusMessage,
            systemImage: viewModel.locationManager.isUsingFallback ? "location.slash" : (viewModel.locationManager.hasUsableLocation ? "location.fill" : "location.circle")
        )
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
    }

    @ViewBuilder
    private func sheetContent(for sheet: HomeSheet) -> some View {
        switch sheet {
        case let .wheel(initialRecommendation):
            DishWheelSheet(
                foodType: viewModel.filter.foodType,
                recommendation: initialRecommendation,
                onSpinAgain: {
                    viewModel.makeRecommendation(foods: foods, profile: profile, logs: dailyLogs)
                },
                onChoose: { recommendationID in
                    pendingRoute = .recommendation(recommendationID)
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        case .externalMeal:
            if let profile {
                AddExternalMealView(profileID: profile.id)
            } else {
                ContentUnavailableView("Profile needed", systemImage: "person.text.rectangle")
            }
        case .profile:
            if let profile {
                UserProfileSetupView(profile: profile)
            } else {
                ContentUnavailableView("Profile not found", systemImage: "person.text.rectangle")
            }
        case .foodLibrary:
            FoodLibraryView { food in
                pendingRoute = .places(
                    viewModel.makeSearchRequest(for: food.name),
                    recommendationID: nil
                )
                activeSheet = nil
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private func destination(for route: HomeRoute) -> some View {
        switch route {
        case let .recommendation(id):
            if let recommendation = viewModel.recommendation(for: id), let profile {
                FoodRecommendationView(
                    recommendation: recommendation,
                    profile: profile,
                    filter: viewModel.filter,
                    nutritionViewModel: viewModel.nutritionViewModel,
                    onFindRestaurants: { request, recommendationID in
                        path.append(.places(request, recommendationID: recommendationID))
                    }
                )
            } else {
                ContentUnavailableView("Recommendation unavailable", systemImage: "fork.knife")
            }
        case let .places(request, recommendationID):
            PlaceMapListView(
                request: request,
                recommendation: recommendationID.flatMap(viewModel.recommendation(for:)),
                nutritionViewModel: viewModel.nutritionViewModel
            )
        }
    }

    private func showSurpriseRecommendation() {
        guard let recommendation = viewModel.makeRecommendation(foods: foods, profile: profile, logs: dailyLogs) else {
            errorMessage = foods.isEmpty
                ? "The food catalog is still being prepared. Please try again in a moment."
                : "Complete your nutrition profile before requesting a recommendation."
            isShowingError = true
            return
        }
        activeSheet = .wheel(recommendation)
    }

    private func completePendingRoute() {
        guard let pendingRoute else { return }
        path.append(pendingRoute)
        self.pendingRoute = nil
    }
}
