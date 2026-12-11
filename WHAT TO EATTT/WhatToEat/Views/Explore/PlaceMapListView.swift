import MapKit
import SwiftUI

@MainActor
struct PlaceMapListView: View {
    @State private var viewModel: ExploreMapViewModel
    @State private var selectedPlaceForNavigation: PlaceDTO?
    @State private var isShowingError = false

    init(request: FoodSearchRequest) {
        _viewModel = State(initialValue: ExploreMapViewModel(request: request))
    }

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                map
                    .frame(height: geometry.size.height * 0.48)

                resultsPanel
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .navigationTitle(viewModel.request.dish.map { "\($0.capitalized) nearby" } ?? "Nearby places")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: PlaceDTO.self) { place in
            PlaceDetailView(place: place)
        }
        .navigationDestination(item: $selectedPlaceForNavigation) { place in
            PlaceDetailView(place: place)
        }
        .task {
            await viewModel.loadPlaces()
        }
        .onChange(of: viewModel.errorMessage) { _, error in
            isShowingError = error != nil
        }
        .alert("Couldn't load places", isPresented: $isShowingError) {
            Button("Try again") {
                Task { await viewModel.retry() }
            }
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "Please try again in a moment.")
        }
    }

    private var map: some View {
        Map(position: $viewModel.cameraPosition) {
            ForEach(viewModel.places) { place in
                Annotation(place.name, coordinate: place.coordinate, anchor: .bottom) {
                    Button {
                        viewModel.focus(on: place)
                        selectedPlaceForNavigation = place
                    } label: {
                        Image(systemName: viewModel.selectedPlaceID == place.id ? "fork.knife.circle.fill" : "mappin.circle.fill")
                            .font(.system(size: 34))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, viewModel.selectedPlaceID == place.id ? .orange : .red)
                            .background(.white, in: Circle())
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open \(place.name)")
                }
            }
        }
        .mapControls {
            MapCompass()
            MapScaleView()
        }
        .overlay(alignment: .topLeading) {
            if let message = viewModel.resultMessage {
                Label(message, systemImage: "info.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(.regularMaterial, in: Capsule())
                    .padding(12)
            }
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView("Finding places…")
                    .padding(18)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var resultsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(viewModel.request.dish.map { "Places for \($0)" } ?? viewModel.request.filter.foodType.title)
                        .font(.headline)
                    Text("Within \(Int(viewModel.request.filter.radiusKm)) km · \(viewModel.request.filter.budget.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(viewModel.places.count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)

            if viewModel.places.isEmpty && !viewModel.isLoading {
                ContentUnavailableView(
                    "No places found",
                    systemImage: "mappin.slash",
                    description: Text("Try a wider distance or a different food type.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(viewModel.places) { place in
                            Button {
                                viewModel.focus(on: place)
                                selectedPlaceForNavigation = place
                            } label: {
                                PlaceRowCard(place: place)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 14)
                }
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }
}
