import SwiftUI
import UIKit

@MainActor
struct GoogleMapsLinkButton: View {
    enum Destination: Equatable {
        case place
        case directions
    }

    let place: PlaceDTO
    let destination: Destination
    var iconOnly = false

    @State private var isShowingError = false

    private var title: String {
        destination == .place ? "Open in Google Maps" : "Get Directions"
    }

    private var symbol: String {
        destination == .place ? "map" : "arrow.triangle.turn.up.right.diamond"
    }

    var body: some View {
        Button(action: openMaps) {
            if iconOnly {
                Image(systemName: symbol)
                    .frame(width: 36, height: 36)
                    .contentShape(Rectangle())
            } else {
                Label(title, systemImage: symbol)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
            }
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(iconOnly ? "\(title) for \(place.restaurantName)" : title)
        .alert("Google Maps couldn't be opened", isPresented: $isShowingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Please check that a browser is available and try again.")
        }
    }

    private func openMaps() {
        let primaryURL: URL?
        switch destination {
        case .place:
            primaryURL = GoogleMapsURLBuilder.locationURL(for: place)
        case .directions:
            primaryURL = GoogleMapsURLBuilder.directionsURL(for: place)
        }

        guard let primaryURL else {
            isShowingError = true
            return
        }

        UIApplication.shared.open(primaryURL, options: [:]) { succeeded in
            guard !succeeded else { return }
            let fallback = destination == .place ? GoogleMapsURLBuilder.searchURL(for: place) : nil
            if let fallback, fallback != primaryURL {
                UIApplication.shared.open(fallback, options: [:]) { fallbackSucceeded in
                    if !fallbackSucceeded {
                        Task { @MainActor in isShowingError = true }
                    }
                }
            } else {
                Task { @MainActor in isShowingError = true }
            }
        }
    }
}
