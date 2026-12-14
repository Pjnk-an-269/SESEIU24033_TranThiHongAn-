import MapKit
import SwiftData
import SwiftUI

@MainActor
struct PlaceDetailView: View {
    let place: PlaceDTO
    let recommendation: FoodRecommendation?
    let nutritionViewModel: NutritionViewModel?

    @Environment(\.modelContext) private var modelContext
    @Query private var savedPlaces: [SavedPlace]
    @Query private var profiles: [UserProfile]
    @Query private var dailyLogs: [DailyLog]
    @State private var notes = ""
    @State private var hasLoadedNotes = false
    @State private var errorMessage: String?
    @State private var isShowingError = false
    @State private var mealTime = MealTime.suggested()
    @State private var didJustConfirmRecommendation = false
    @State private var isSavingRecommendation = false

    init(
        place: PlaceDTO,
        recommendation: FoodRecommendation? = nil,
        nutritionViewModel: NutritionViewModel? = nil
    ) {
        self.place = place
        self.recommendation = recommendation
        self.nutritionViewModel = nutritionViewModel
    }

    private var savedPlace: SavedPlace? {
        savedPlaces.first { $0.placeID == place.id }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                photoSection
                titleSection
                informationSection
                notesSection
                actionsSection
            }
            .padding(20)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Place details")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: loadSavedNotes)
        .onChange(of: savedPlace?.placeID) { _, _ in
            loadSavedNotes()
        }
        .alert("Couldn't save changes", isPresented: $isShowingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
    }

    @ViewBuilder
    private var photoSection: some View {
        if let resourceName = place.photoResourceName,
           let photoURL = GoogleMapsURLBuilder.photoMediaURL(for: resourceName) {
            VStack(alignment: .leading, spacing: 6) {
                AsyncImage(url: photoURL) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 190)
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity, minHeight: 190, maxHeight: 230)
                            .clipped()
                    case .failure:
                        Label("Restaurant photo unavailable", systemImage: "photo")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 190)
                    @unknown default:
                        EmptyView()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                if let attribution = place.photoAttribution, !attribution.isEmpty {
                    if let attributionURI = place.photoAttributionURI,
                       let attributionURL = URL(string: attributionURI), attributionURL.scheme == "https" {
                        Link("Photo: \(attribution)", destination: attributionURL)
                            .font(.caption2)
                    } else {
                        Text("Photo: \(attribution)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(place.name)
                        .font(.largeTitle.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(place.address)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "fork.knife.circle.fill")
                    .font(.system(size: 42))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .orange)
            }

            HStack(spacing: 14) {
                if let rating = place.rating {
                    Label(String(format: "%.1f", rating), systemImage: "star.fill")
                        .foregroundStyle(.orange)
                    if let count = place.ratingCount {
                        Text("\(count) ratings")
                            .foregroundStyle(.secondary)
                            .padding(.leading, -10)
                    }
                }
                Text(place.priceLabel)
                    .foregroundStyle(.secondary)
                if place.distanceKm >= 0 {
                    Label(String(format: "%.1f km away", place.distanceKm), systemImage: "location")
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var informationSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("Good to know")
                .font(.headline)
            if let isOpenNow = place.isOpenNow {
                Label(isOpenNow ? "Open now" : "Closed now", systemImage: isOpenNow ? "clock.fill" : "clock")
                    .foregroundStyle(isOpenNow ? Color.green : Color.secondary)
            }
            Label(place.address, systemImage: "mappin.and.ellipse")
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let lastVisitedAt = savedPlace?.lastVisitedAt {
                Label("Last visited \(lastVisitedAt.formatted(date: .abbreviated, time: .omitted))", systemImage: "checkmark.circle")
                    .foregroundStyle(.secondary)
            }
            if let openingHours = place.openingHours, !openingHours.isEmpty {
                DisclosureGroup("Opening hours") {
                    ForEach(openingHours, id: \.self) { line in
                        Text(line)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .font(.subheadline)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Your notes")
                    .font(.headline)
                Spacer()
                if savedPlace != nil {
                    Button("Save note", action: persistNotes)
                        .font(.subheadline.weight(.semibold))
                }
            }
            TextField("Add a note, like “less sugar, medium spicy”", text: $notes, axis: .vertical)
                .lineLimit(3...6)
                .textFieldStyle(.plain)
                .padding(12)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                .accessibilityLabel("Personal note")
            if savedPlace == nil {
                Text("Save this place to keep your note.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var actionsSection: some View {
        VStack(spacing: 12) {
            Button(action: toggleSaved) {
                Label(savedPlace == nil ? "Save place" : "Remove from saved", systemImage: savedPlace == nil ? "heart" : "heart.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
            .tint(savedPlace == nil ? .orange : .pink)
            .controlSize(.large)

            if savedPlace != nil {
                Button(action: markVisited) {
                    Label("Mark as visited", systemImage: "checkmark.circle")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
            }

            if recommendation != nil, profile != nil, nutritionViewModel != nil {
                Picker("Meal time", selection: $mealTime) {
                    ForEach(MealTime.allCases) { time in
                        Text(time.title).tag(time)
                    }
                }
                .pickerStyle(.menu)

                Button(action: confirmRecommendation) {
                    Label(isRecommendationConfirmed ? "Meal confirmed" : "Confirm This Meal", systemImage: isRecommendationConfirmed ? "checkmark.circle.fill" : "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(isRecommendationConfirmed || isSavingRecommendation)

                if isRecommendationConfirmed {
                    Text("This meal is in your daily nutrition log.")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }

            if place.isSamplePlace {
                Label("Sample place · verified map links unavailable", systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                GoogleMapsLinkButton(place: place, destination: .place)
                    .controlSize(.large)
                GoogleMapsLinkButton(place: place, destination: .directions)
                    .controlSize(.large)
            }

            Button(action: openDirections) {
                Label("Directions in Apple Maps", systemImage: "apple.logo")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    private func loadSavedNotes() {
        guard !hasLoadedNotes || savedPlace != nil else { return }
        notes = savedPlace?.notes ?? ""
        hasLoadedNotes = true
    }

    private func toggleSaved() {
        if let savedPlace {
            modelContext.delete(savedPlace)
        } else {
            modelContext.insert(SavedPlace(place: place, notes: notes))
        }
        saveContext()
    }

    private func persistNotes() {
        guard let savedPlace else { return }
        savedPlace.notes = notes
        saveContext()
    }

    private func markVisited() {
        guard let savedPlace else { return }
        savedPlace.lastVisitedAt = .now
        saveContext()
    }

    private func saveContext() {
        do {
            try modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }

    private func openDirections() {
        let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate))
        mapItem.name = place.name
        mapItem.openInMaps()
    }

    private var profile: UserProfile? {
        profiles.first(where: \.hasValidMeasurements)
    }

    private var isRecommendationConfirmed: Bool {
        guard let recommendation else { return false }
        return didJustConfirmRecommendation || dailyLogs.contains { $0.confirmationID == recommendation.id }
    }

    private func confirmRecommendation() {
        guard let recommendation, let profile, let nutritionViewModel, !isSavingRecommendation else { return }
        isSavingRecommendation = true
        defer { isSavingRecommendation = false }
        do {
            try nutritionViewModel.confirmMeal(
                recommendation,
                profile: profile,
                mealTime: mealTime,
                in: modelContext
            )
            didJustConfirmRecommendation = true
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }
}
