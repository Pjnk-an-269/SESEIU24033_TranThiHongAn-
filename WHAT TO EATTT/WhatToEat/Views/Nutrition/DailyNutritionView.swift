import SwiftData
import SwiftUI

private enum DailyNutritionSheet: Identifiable {
    case addMeal(profileID: UUID, date: Date)
    case editMeal(DailyLog)
    case editProfile(UserProfile)

    var id: String {
        switch self {
        case .addMeal: "add-meal"
        case let .editMeal(log): "edit-\(log.id.uuidString)"
        case let .editProfile(profile): "profile-\(profile.id.uuidString)"
        }
    }
}

@MainActor
struct DailyNutritionView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DailyLog.date, order: .reverse) private var dailyLogs: [DailyLog]
    @Query private var profiles: [UserProfile]

    @State private var viewModel = DailyNutritionViewModel()
    @State private var activeSheet: DailyNutritionSheet?
    @State private var errorMessage: String?
    @State private var isShowingError = false

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            Group {
                if let profile, profile.hasValidMeasurements {
                    nutritionList(profile: profile)
                } else {
                    ContentUnavailableView(
                        "Set up your nutrition profile",
                        systemImage: "person.text.rectangle",
                        description: Text("Add a few details to estimate your daily calorie target.")
                    )
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("My Nutrition")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if let profile {
                        Button {
                            activeSheet = .addMeal(profileID: profile.id, date: viewModel.defaultEntryDate())
                        } label: {
                            Label("Add external meal", systemImage: "plus")
                        }
                        .accessibilityLabel("Add external meal")

                        Button {
                            activeSheet = .editProfile(profile)
                        } label: {
                            Image(systemName: "person.crop.circle")
                        }
                        .accessibilityLabel("Edit nutrition profile")
                    }
                }
            }
            .sheet(item: $activeSheet) { sheet in
                sheetContent(sheet)
            }
            .alert("Couldn't update nutrition log", isPresented: $isShowingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage ?? "Please try again.")
            }
        }
    }

    @ViewBuilder
    private func nutritionList(profile: UserProfile) -> some View {
        let summary = viewModel.summary(logs: dailyLogs, profile: profile)
        List {
            Section {
                DatePicker("Review day", selection: $viewModel.selectedDate, in: ...Date.now, displayedComponents: .date)
                    .datePickerStyle(.compact)
            }

            Section {
                NutritionProgressView(summary: summary, dailyTarget: profile.dailyCalorieTarget, compact: false)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            ForEach(MealTime.allCases) { mealTime in
                Section(mealTime.title) {
                    let entries = viewModel.logs(dailyLogs, for: mealTime, profile: profile)
                    if entries.isEmpty {
                        Text("No meals logged")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(entries) { log in
                            Button {
                                activeSheet = .editMeal(log)
                            } label: {
                                mealRow(log)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    delete(log)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
    }

    private func mealRow(_ log: DailyLog) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(log.foodName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(Int(log.calories.rounded())) kcal")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.primary)
            }
            HStack(spacing: 10) {
                Text(log.date.formatted(date: .omitted, time: .shortened))
                if log.protein > 0 { Text("P \(Int(log.protein.rounded())) g") }
                if log.fat > 0 { Text("F \(Int(log.fat.rounded())) g") }
                if log.carbohydrates > 0 { Text("C \(Int(log.carbohydrates.rounded())) g") }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func sheetContent(_ sheet: DailyNutritionSheet) -> some View {
        switch sheet {
        case let .addMeal(profileID, date):
            AddExternalMealView(profileID: profileID, date: date)
        case let .editMeal(log):
            FoodLogDetailView(log: log)
        case let .editProfile(profile):
            UserProfileSetupView(profile: profile)
        }
    }

    private func delete(_ log: DailyLog) {
        modelContext.delete(log)
        do {
            try modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }
}
