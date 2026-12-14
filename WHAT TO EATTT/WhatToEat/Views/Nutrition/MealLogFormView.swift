import SwiftData
import SwiftUI

@MainActor
struct MealLogFormView: View {
    let profileID: UUID
    let initialDate: Date
    let editingLog: DailyLog?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Food.name) private var foods: [Food]

    @State private var foodName: String
    @State private var caloriesText: String
    @State private var proteinText: String
    @State private var fatText: String
    @State private var carbohydratesText: String
    @State private var mealTime: MealTime
    @State private var date: Date
    @State private var selectedFoodID: UUID?
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var submissionID = UUID()

    init(profileID: UUID, initialDate: Date = .now, editingLog: DailyLog? = nil) {
        self.profileID = profileID
        self.initialDate = editingLog?.date ?? initialDate
        self.editingLog = editingLog
        _foodName = State(initialValue: editingLog?.foodName ?? "")
        _caloriesText = State(initialValue: Self.text(for: editingLog?.calories))
        _proteinText = State(initialValue: Self.text(for: editingLog?.protein))
        _fatText = State(initialValue: Self.text(for: editingLog?.fat))
        _carbohydratesText = State(initialValue: Self.text(for: editingLog?.carbohydrates))
        _mealTime = State(initialValue: editingLog?.mealTime ?? MealTime.suggested(for: initialDate))
        _date = State(initialValue: editingLog?.date ?? initialDate)
        _selectedFoodID = State(initialValue: editingLog?.foodID)
    }

    var body: some View {
        Form {
            Section("Meal") {
                TextField("Food name", text: $foodName)
                    .textInputAutocapitalization(.words)
                Picker("Meal time", selection: $mealTime) {
                    ForEach(MealTime.allCases) { time in
                        Text(time.title).tag(time)
                    }
                }
                DatePicker("Date and time", selection: $date, in: ...Date.now, displayedComponents: [.date, .hourAndMinute])
            }

            Section("Optional nutrition estimate") {
                Picker("Fill from food catalog", selection: $selectedFoodID) {
                    Text("No catalog estimate").tag(Optional<UUID>.none)
                    ForEach(foods) { food in
                        Text(food.name).tag(Optional(food.id))
                    }
                }
                NumericEntryRow(title: "Calories", unit: "kcal", value: $caloriesText)
                NumericEntryRow(title: "Protein", unit: "g", value: $proteinText)
                NumericEntryRow(title: "Fat", unit: "g", value: $fatText)
                NumericEntryRow(title: "Carbohydrates", unit: "g", value: $carbohydratesText)
                Text("Catalog values are approximate. Leave a field blank if you don't know it; blank values are recorded as 0 rather than guessed.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let errorMessage {
                Section {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(editingLog == nil ? "Add external meal" : "Edit meal")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(isSaving || foodName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .onChange(of: selectedFoodID) { _, foodID in
            guard let foodID, let food = foods.first(where: { $0.id == foodID }) else { return }
            foodName = food.name
            caloriesText = Self.text(for: food.calories)
            proteinText = Self.text(for: food.estimatedProtein)
            fatText = Self.text(for: food.estimatedFat)
            carbohydratesText = Self.text(for: food.estimatedCarbs)
        }
    }

    private func save() {
        guard !isSaving else { return }
        let trimmedName = foodName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorMessage = "Enter a food name to continue."
            return
        }
        guard let calories = Self.amount(from: caloriesText),
              let protein = Self.amount(from: proteinText),
              let fat = Self.amount(from: fatText),
              let carbohydrates = Self.amount(from: carbohydratesText) else {
            errorMessage = "Nutrition values must be non-negative numbers, or left blank."
            return
        }

        isSaving = true
        defer { isSaving = false }
        let now = Date.now
        let linkedFoodID = selectedFoodID

        if let editingLog {
            editingLog.foodID = linkedFoodID
            editingLog.foodName = trimmedName
            editingLog.calories = calories
            editingLog.protein = protein
            editingLog.fat = fat
            editingLog.carbohydrates = carbohydrates
            editingLog.mealTime = mealTime
            editingLog.date = date
        } else {
            do {
                let existing = try modelContext.fetch(FetchDescriptor<DailyLog>())
                if existing.contains(where: { $0.entryToken == submissionID }) {
                    try modelContext.save()
                    dismiss()
                    return
                }
            } catch {
                errorMessage = "Couldn't check for a duplicate entry. \(error.localizedDescription)"
                return
            }
            modelContext.insert(DailyLog(
                userID: profileID,
                foodID: linkedFoodID,
                entryToken: submissionID,
                foodName: trimmedName,
                calories: calories,
                protein: protein,
                fat: fat,
                carbohydrates: carbohydrates,
                mealTime: mealTime,
                date: date,
                createdAt: now
            ))
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            errorMessage = "Couldn't save this meal. \(error.localizedDescription)"
        }
    }

    private static func amount(from text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        guard let value = Double(trimmed), value.isFinite, value >= 0 else { return nil }
        return value
    }

    private static func text(for value: Double?) -> String {
        guard let value, value > 0 else { return "" }
        return value.rounded() == value ? String(Int(value)) : String(value)
    }
}

private struct NumericEntryRow: View {
    let title: String
    let unit: String
    @Binding var value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("Optional", text: $value)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 100)
            Text(unit)
                .foregroundStyle(.secondary)
        }
    }
}
