import SwiftUI

@MainActor
struct DishWheelSheet: View {
    let foodType: FoodType
    let onSpinAgain: () -> FoodRecommendation?
    let onChoose: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var recommendation: FoodRecommendation
    @State private var rotation = 0.0

    init(
        foodType: FoodType,
        recommendation: FoodRecommendation,
        onSpinAgain: @escaping () -> FoodRecommendation?,
        onChoose: @escaping (UUID) -> Void
    ) {
        self.foodType = foodType
        self.onSpinAgain = onSpinAgain
        self.onChoose = onChoose
        _recommendation = State(initialValue: recommendation)
    }

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 5) {
                Text("Dish wheel")
                    .font(.title2.weight(.bold))
                Text("A little inspiration from \(foodType.title.lowercased())")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [.orange.opacity(0.85), .pink.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 190, height: 190)
                    .shadow(color: .orange.opacity(0.2), radius: 16, y: 8)
                Circle()
                    .strokeBorder(.white.opacity(0.65), lineWidth: 2)
                    .frame(width: 170, height: 170)
                    .rotationEffect(.degrees(rotation))
                VStack(spacing: 8) {
                    Image(systemName: "fork.knife")
                        .font(.title2.weight(.semibold))
                    Text(recommendation.food.name)
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 12)
                }
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Recommended dish: \(recommendation.food.name)")

            Text(recommendation.nutritionSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            HStack(spacing: 12) {
                Button(action: spinAgain) {
                    Label("Spin again", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    onChoose(recommendation.id)
                    dismiss()
                } label: {
                    Text("Find places")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private func spinAgain() {
        guard let nextRecommendation = onSpinAgain() else { return }
        withAnimation(.spring(response: 0.65, dampingFraction: 0.7)) {
            rotation += 540 + Double.random(in: 0...360)
            recommendation = nextRecommendation
        }
    }
}
