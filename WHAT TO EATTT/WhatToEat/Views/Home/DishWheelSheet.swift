import SwiftUI

@MainActor
struct DishWheelSheet: View {
    let foodType: FoodType
    let onChoose: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedDish: String
    @State private var rotation = 0.0

    init(foodType: FoodType, onChoose: @escaping (String) -> Void) {
        self.foodType = foodType
        self.onChoose = onChoose
        _selectedDish = State(initialValue: foodType.keywords.randomElement() ?? "pho")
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
                    Text(selectedDish.capitalized)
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
            .accessibilityLabel("Selected dish: \(selectedDish)")

            HStack(spacing: 12) {
                Button(action: spinAgain) {
                    Label("Spin again", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)

                Button {
                    onChoose(selectedDish)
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
        let nextDish = foodType.keywords.randomElement() ?? "pho"
        withAnimation(.spring(response: 0.65, dampingFraction: 0.7)) {
            rotation += 540 + Double.random(in: 0...360)
            selectedDish = nextDish
        }
    }
}
