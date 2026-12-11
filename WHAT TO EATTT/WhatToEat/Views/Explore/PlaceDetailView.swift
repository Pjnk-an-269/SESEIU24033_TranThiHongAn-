import MapKit
import SwiftData
import SwiftUI

@MainActor
struct PlaceDetailView: View {
    let place: PlaceDTO

    @Environment(\.modelContext) private var modelContext
    @Query private var savedPlaces: [SavedPlace]
    @State private var notes = ""
    @State private var hasLoadedNotes = false
    @State private var errorMessage: String?
    @State private var isShowingError = false

    private var savedPlace: SavedPlace? {
        savedPlaces.first { $0.placeID == place.id }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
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

            Button(action: openDirections) {
                Label("Get directions", systemImage: "arrow.triangle.turn.up.right.diamond")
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
}
