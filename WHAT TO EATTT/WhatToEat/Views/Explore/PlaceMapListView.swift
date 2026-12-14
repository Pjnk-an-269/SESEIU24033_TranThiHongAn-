import CoreLocation
import MapKit
import SwiftUI
import UIKit

@MainActor
struct PlaceMapListView: View {
    let recommendation: FoodRecommendation?
    let nutritionViewModel: NutritionViewModel?

    @State private var viewModel: ExploreMapViewModel
    @State private var selectedPlaceForNavigation: PlaceDTO?
    @State private var locationQuery = ""
    @State private var isEditingLocation = false
    @State private var visibleRegion: MKCoordinateRegion?
    @Environment(\.openURL) private var openURL

    init(
        request: FoodSearchRequest,
        recommendation: FoodRecommendation? = nil,
        nutritionViewModel: NutritionViewModel? = nil
    ) {
        self.recommendation = recommendation
        self.nutritionViewModel = nutritionViewModel
        _viewModel = State(initialValue: ExploreMapViewModel(request: request))
    }

    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                map
                    .frame(height: geometry.size.height * 0.46)

                resultsPanel
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
        }
        .navigationTitle(viewModel.request.dish.map { "\($0) nearby" } ?? "Nearby places")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $selectedPlaceForNavigation) { place in
            PlaceDetailView(place: place, recommendation: recommendation, nutritionViewModel: nutritionViewModel)
        }
        .task { await viewModel.loadPlaces() }
        .onChange(of: viewModel.locationManager.locationRevision) { _, _ in
            Task { await viewModel.retry() }
        }
    }

    private var map: some View {
        Map(position: $viewModel.cameraPosition) {
            if let center = viewModel.searchCenter {
                if viewModel.locationManager.source == .currentLocation {
                    UserAnnotation()
                } else {
                    Annotation(viewModel.locationLabel, coordinate: center, anchor: .center) {
                        ZStack {
                            Circle().fill(.blue.opacity(0.2)).frame(width: 38, height: 38)
                            Circle().fill(.blue).frame(width: 16, height: 16)
                            Circle().stroke(.white, lineWidth: 3).frame(width: 16, height: 16)
                        }
                        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                        .accessibilityLabel(viewModel.locationLabel)
                    }
                }
            }

            ForEach(pinGroups.indices, id: \.self) { index in
                let group = pinGroups[index]
                if let place = group.first {
                    Annotation(group.count > 1 ? "\(group.count) nearby restaurants" : place.name, coordinate: place.coordinate, anchor: .bottom) {
                        Button {
                            viewModel.focus(on: place, clusteredCount: group.count)
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: viewModel.selectedPlaceID == place.id ? "fork.knife.circle.fill" : "mappin.circle.fill")
                                    .font(.system(size: viewModel.selectedPlaceID == place.id ? 38 : 32))
                                    .symbolRenderingMode(.palette)
                                    .foregroundStyle(.white, viewModel.selectedPlaceID == place.id ? .orange : .red)
                                    .background(.white, in: Circle())
                                    .clipShape(Circle())
                                if group.count > 1 {
                                    Text("\(group.count)")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.white)
                                        .padding(4)
                                        .background(.blue, in: Circle())
                                        .offset(x: 5, y: -5)
                                }
                            }
                            .shadow(color: .black.opacity(0.22), radius: 4, y: 2)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(group.count > 1 ? "Zoom in on \(group.count) nearby restaurants" : "Select \(place.name)")
                    }
                }
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .onMapCameraChange(frequency: .continuous) { context in
            visibleRegion = context.region
        }
        .overlay(alignment: .topLeading) {
            if let message = viewModel.resultMessage {
                Label(message, systemImage: viewModel.isUsingDemoData ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(.regularMaterial, in: Capsule())
                    .padding(12)
                    .lineLimit(2)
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

    private var pinGroups: [[PlaceDTO]] {
        let centerLatitude = visibleRegion?.center.latitude ?? viewModel.searchCenter?.latitude ?? 10.87
        let span = visibleRegion?.span.longitudeDelta ?? (viewModel.request.filter.radiusKm * 2.2 / 111)
        let mapWidthInMeters = span * 111_320 * max(0.25, cos(centerLatitude * .pi / 180))
        let clusterDistanceMeters = max(24, min(900, mapWidthInMeters / 32))
        var groups: [[PlaceDTO]] = []
        for place in viewModel.places {
            if let index = groups.firstIndex(where: { group in
                guard let representative = group.first else { return false }
                let distance = CLLocation(latitude: representative.latitude, longitude: representative.longitude)
                    .distance(from: CLLocation(latitude: place.latitude, longitude: place.longitude))
                return distance < clusterDistanceMeters
            }) {
                groups[index].append(place)
            } else {
                groups.append([place])
            }
        }
        return groups
    }

    private var resultsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(viewModel.request.dish.map { "Places for \($0)" } ?? viewModel.request.filter.foodType.title)
                        .font(.headline)
                    Text("Within \(Int(viewModel.request.filter.radiusKm)) km · \(viewModel.request.filter.budget.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                radiusPicker
                Text("\(viewModel.places.count)")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(viewModel.places.count) places")
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            locationControls

            if let dish = viewModel.request.dish {
                Text("Dish search suggestions for \(dish). Google results do not confirm current menu availability.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            } else if viewModel.request.filter.foodType != .all {
                Text("Search matches for \(viewModel.request.filter.foodType.title). Menus are not verified by Google Places.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            } else {
                Text("Nearby restaurants, sorted by distance from \(viewModel.locationLabel).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
            }

            if !viewModel.places.isEmpty, let error = viewModel.errorMessage {
                errorCard(error)
                    .padding(.horizontal, 14)
            }

            if viewModel.places.isEmpty && !viewModel.isLoading {
                emptyResults
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(viewModel.places) { place in
                                PlaceRowCard(
                                    place: place,
                                    onSelect: {
                                        viewModel.focus(on: place)
                                        selectedPlaceForNavigation = place
                                    },
                                    isSelected: viewModel.selectedPlaceID == place.id
                                )
                                .id(place.id)
                            }

                            if viewModel.canLoadMore {
                                Button {
                                    Task { await viewModel.loadMore() }
                                } label: {
                                    if viewModel.isLoadingMore {
                                        ProgressView("Loading more…")
                                            .frame(maxWidth: .infinity)
                                    } else {
                                        Label("Load More", systemImage: "arrow.down.circle")
                                            .frame(maxWidth: .infinity)
                                    }
                                }
                                .buttonStyle(.bordered)
                                .padding(.vertical, 4)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 14)
                    }
                    .onChange(of: viewModel.selectedPlaceID) { _, identifier in
                        guard let identifier else { return }
                        withAnimation(.easeInOut(duration: 0.25)) {
                            proxy.scrollTo(identifier, anchor: .center)
                        }
                    }
                }
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var radiusPicker: some View {
        Menu {
            ForEach([1.0, 3.0, 5.0, 10.0], id: \.self) { radius in
                Button("\(Int(radius)) km") {
                    Task { await viewModel.setRadius(radius) }
                }
            }
        } label: {
            Label("\(Int(viewModel.request.filter.radiusKm)) km", systemImage: "circle.dashed")
                .font(.caption.weight(.semibold))
        }
        .accessibilityLabel("Search radius, \(Int(viewModel.request.filter.radiusKm)) kilometers")
    }

    private var locationControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: viewModel.locationManager.isUsingFallback ? "location.slash" : "location.fill")
                    .foregroundStyle(viewModel.locationManager.isUsingFallback ? .orange : .blue)
                Text(viewModel.locationManager.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Spacer(minLength: 4)
                if viewModel.locationManager.coordinate != nil {
                    Button(isEditingLocation ? "Done" : "Change") {
                        isEditingLocation.toggle()
                    }
                    .font(.caption.weight(.semibold))
                }
            }
            .padding(.horizontal, 16)

            if isEditingLocation || viewModel.locationManager.coordinate == nil {
                HStack(spacing: 8) {
                    TextField("Search near a district or landmark", text: $locationQuery)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.search)
                        .onSubmit { Task { await searchManualLocation() } }
                    Button {
                        Task { await searchManualLocation() }
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Search this location")
                }
                .padding(.horizontal, 14)

                HStack(spacing: 10) {
                    Button("Use Current Location") {
                        viewModel.requestCurrentLocation()
                    }
                    .buttonStyle(.bordered)
                    if viewModel.locationManager.authorizationStatus == .denied || viewModel.locationManager.authorizationStatus == .restricted {
                        Button("Settings") {
                            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                                openURL(settingsURL)
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    Button("Use Demo Location") {
                        Task { await viewModel.enableDemoMode() }
                    }
                    .buttonStyle(.bordered)
                }
                .font(.caption)
                .padding(.horizontal, 14)
            }
        }
        .padding(.vertical, 5)
        .background(Color(uiColor: .secondarySystemGroupedBackground).opacity(0.75), in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 14)
    }

    @ViewBuilder
    private var emptyResults: some View {
        if viewModel.locationManager.coordinate == nil {
            ContentUnavailableView {
                Label("Location Required", systemImage: "location.slash")
            } description: {
                Text("Allow location access or search near a place name. Simulator location comes from Xcode's Features → Location setting.")
            }
        } else if viewModel.isAPIConfigurationMissing {
            ContentUnavailableView {
                Label("API Configuration Required", systemImage: "key.horizontal")
            } description: {
                Text(viewModel.errorMessage ?? "Add a Google Places API key or use the clearly labeled offline demo.")
            } actions: {
                Button("Use Demo Mode") { Task { await viewModel.enableDemoMode() } }
                    .buttonStyle(.borderedProminent)
            }
        } else if viewModel.errorMessage != nil {
            ContentUnavailableView {
                Label("Live Search Unavailable", systemImage: "wifi.exclamationmark")
            } description: {
                Text(viewModel.errorMessage ?? "Retry the Google Places request or switch to sample data for an offline demonstration.")
            } actions: {
                Button("Retry") { Task { await viewModel.retry() } }
                    .buttonStyle(.borderedProminent)
                Button("Use Demo Mode") { Task { await viewModel.enableDemoMode() } }
                    .buttonStyle(.bordered)
            }
        } else {
            ContentUnavailableView {
                Label("No Places Found", systemImage: "mappin.slash")
            } description: {
                Text("Try another dish, change the search radius, or check the selected location.")
            } actions: {
                Button("Retry") { Task { await viewModel.retry() } }
                    .buttonStyle(.bordered)
            }
        }
    }

    private func errorCard(_ error: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(error, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(.primary)
            HStack {
                Button("Retry") { Task { await viewModel.retry() } }
                    .buttonStyle(.bordered)
                if !viewModel.isUsingDemoData {
                    Button("Use Demo Mode") { Task { await viewModel.enableDemoMode() } }
                        .buttonStyle(.bordered)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }

    private func searchManualLocation() async {
        await viewModel.chooseManualLocation(locationQuery)
        if viewModel.locationManager.coordinate != nil { isEditingLocation = false }
    }
}
