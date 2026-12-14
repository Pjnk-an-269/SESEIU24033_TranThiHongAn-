import SwiftData
import SwiftUI

@MainActor
struct UserProfileSetupView: View {
    let profile: UserProfile?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: UserProfileViewModel

    init(profile: UserProfile? = nil) {
        self.profile = profile
        _viewModel = State(initialValue: UserProfileViewModel(profile: profile))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(profile == nil ? "A few details help us estimate a daily calorie target and balance suggestions around your day." : "Update these details to refresh your daily estimate.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Section("About you") {
                    TextField("Height (cm)", text: $viewModel.heightText)
                        .keyboardType(.decimalPad)
                    TextField("Weight (kg)", text: $viewModel.weightText)
                        .keyboardType(.decimalPad)
                    TextField("Age", text: $viewModel.ageText)
                        .keyboardType(.numberPad)
                    Picker("Sex", selection: $viewModel.sex) {
                        ForEach(Sex.allCases) { sex in
                            Text(sex.title).tag(sex)
                        }
                    }
                }

                Section("Activity and goal") {
                    Picker("Activity level", selection: $viewModel.activityLevel) {
                        ForEach(ActivityLevel.allCases) { level in
                            Text(level.title).tag(level)
                        }
                    }
                    Picker("Nutrition goal", selection: $viewModel.goal) {
                        ForEach(NutritionGoal.allCases) { goal in
                            Text(goal.title).tag(goal)
                        }
                    }
                }

                if let target = viewModel.estimatedDailyTarget {
                    Section("Your estimate") {
                        Text("Your estimated daily calorie target is \(Int(target.rounded())) kcal.")
                            .font(.headline)
                        Text("This is a general estimate based on Mifflin–St Jeor and your activity selection. It is not medical advice. Eat Freely uses estimated maintenance calories without a weight-loss adjustment.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(profile == nil ? "Welcome to WhatToEat" : "Nutrition profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if profile != nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(profile == nil ? "Continue" : "Save") {
                        if viewModel.save(in: modelContext, updating: profile) {
                            dismiss()
                        }
                    }
                    .disabled(viewModel.estimatedDailyTarget == nil)
                }
            }
        }
        .tint(.orange)
    }
}
