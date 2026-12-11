import SwiftUI

@MainActor
struct HomeFilterView: View {
    @State private var viewModel = HomeFilterViewModel()
    @State private var searchRequest: FoodSearchRequest?
    @State private var isShowingDishWheel = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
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
            .navigationDestination(item: $searchRequest) { request in
                PlaceMapListView(request: request)
            }
            .sheet(isPresented: $isShowingDishWheel) {
                DishWheelSheet(foodType: viewModel.filter.foodType) { dish in
                    searchRequest = viewModel.makeSearchRequest(for: dish)
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
                guard !isShowingDishWheel else { return }
                isShowingDishWheel = true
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
        .padding(.vertical, 4)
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
                searchRequest = viewModel.makeSearchRequest()
            } label: {
                Label("Find nearby places", systemImage: "map")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Button {
                isShowingDishWheel = true
            } label: {
                Label("Surprise me", systemImage: "shuffle")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    private var locationStatus: some View {
        Label(viewModel.locationManager.statusMessage, systemImage: viewModel.locationManager.isUsingFallback ? "location.slash" : "location.fill")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 2)
    }
}
