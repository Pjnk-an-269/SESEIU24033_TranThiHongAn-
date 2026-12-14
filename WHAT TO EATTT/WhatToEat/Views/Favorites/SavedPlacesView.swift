import SwiftData
import SwiftUI

@MainActor
struct SavedPlacesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedPlace.savedAt, order: .reverse) private var savedPlaces: [SavedPlace]

    var body: some View {
        NavigationStack {
            Group {
                if savedPlaces.isEmpty {
                    ContentUnavailableView(
                        "No saved places yet",
                        systemImage: "heart",
                        description: Text("Save a restaurant you like and it will be easy to find next time.")
                    )
                } else {
                    List {
                        ForEach(savedPlaces, id: \.placeID) { savedPlace in
                            HStack(spacing: 4) {
                                NavigationLink(value: savedPlace.placeDTO) {
                                VStack(alignment: .leading, spacing: 8) {
                                    PlaceRowCard(place: savedPlace.placeDTO, showsGoogleMapsButton: false)
                                    if !savedPlace.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                        Label(savedPlace.notes, systemImage: "note.text")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                            .padding(.horizontal, 4)
                                    }
                                    if let lastVisitedAt = savedPlace.lastVisitedAt {
                                        Text("Last visited \(lastVisitedAt.formatted(date: .abbreviated, time: .omitted))")
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                            .padding(.horizontal, 4)
                                    }
                                }
                                .padding(.vertical, 5)
                            }
                                if !savedPlace.placeDTO.isSamplePlace {
                                    GoogleMapsLinkButton(place: savedPlace.placeDTO, destination: .place, iconOnly: true)
                                }
                            }
                            .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }
                        .onDelete(perform: deleteSavedPlaces)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Saved places")
            .navigationDestination(for: PlaceDTO.self) { place in
                PlaceDetailView(place: place)
            }
        }
    }

    private func deleteSavedPlaces(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(savedPlaces[index])
        }
        try? modelContext.save()
    }
}
