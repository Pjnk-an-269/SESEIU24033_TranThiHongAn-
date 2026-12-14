import SwiftUI

struct NutritionProgressView: View {
    let summary: DailyNutritionSummary
    let dailyTarget: Double
    var compact = true

    private var remainingText: String {
        if summary.remainingCalories < 0 {
            return "\(Int(abs(summary.remainingCalories).rounded())) kcal over target"
        }
        return "\(Int(summary.remainingCalories.rounded())) kcal remaining"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 10 : 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    if compact {
                        Text("Today's nutrition")
                            .font(.headline)
                    }
                    Text("\(Int(summary.calories.rounded())) / \(Int(dailyTarget.rounded())) kcal")
                        .font(compact ? .title3.weight(.bold) : .title2.weight(.bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                Spacer()
                if !compact {
                    Text("\(summary.mealCount) \(summary.mealCount == 1 ? "meal" : "meals")")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: min(max(summary.calorieProgress, 0), 1))
                .tint(summary.calorieProgress > 1 ? .orange : .green)
                .accessibilityLabel("Daily calorie progress")
                .accessibilityValue("\(Int(summary.calorieProgress * 100)) percent")

            Text(remainingText)
                .font(compact ? .subheadline : .body.weight(.medium))
                .foregroundStyle(summary.remainingCalories < 0 ? .orange : .secondary)

            if !compact {
                HStack(spacing: 0) {
                    macroValue("Protein", grams: summary.protein)
                    Spacer(minLength: 8)
                    macroValue("Fat", grams: summary.fat)
                    Spacer(minLength: 8)
                    macroValue("Carbs", grams: summary.carbohydrates)
                }
                .padding(.top, 2)
                Text("Calorie targets and meal nutrition are estimates, not medical advice.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(compact ? 16 : 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        }
        .animation(.easeInOut(duration: 0.2), value: summary.calories)
    }

    private func macroValue(_ title: String, grams: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(Int(grams.rounded())) g")
                .font(.subheadline.weight(.semibold).monospacedDigit())
        }
    }
}
