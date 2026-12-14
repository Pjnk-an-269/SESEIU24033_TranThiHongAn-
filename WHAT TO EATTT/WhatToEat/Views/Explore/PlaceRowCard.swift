import SwiftUI

@MainActor
struct PlaceRowCard: View {
    let place: PlaceDTO
    var onSelect: (() -> Void)? = nil
    var showsGoogleMapsButton = true
    var isSelected = false

    var body: some View {
        HStack(spacing: 4) {
            if let onSelect {
                Button(action: onSelect) {
                    placeContent
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                placeContent
            }

            if showsGoogleMapsButton && !place.isSamplePlace {
                GoogleMapsLinkButton(place: place, destination: .place, iconOnly: true)
                    .buttonStyle(.plain)
                    .padding(.trailing, 4)
            }
        }
        .padding(.vertical, 6)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(isSelected ? Color.orange : .clear, lineWidth: 2)
        }
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var placeContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(place.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(place.priceLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(place.address)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            HStack(spacing: 12) {
                if let rating = place.rating {
                    Label(String(format: "%.1f", rating), systemImage: "star.fill")
                        .foregroundStyle(.orange)
                    if let count = place.userRatingCount {
                        Text("(\(count))")
                            .foregroundStyle(.secondary)
                            .padding(.leading, -10)
                    }
                } else {
                    Label("No ratings yet", systemImage: "star")
                        .foregroundStyle(.secondary)
                }

                if place.distanceKm >= 0 {
                    Label(String(format: "%.1f km", place.distanceKm), systemImage: "location")
                        .foregroundStyle(.secondary)
                }

                if let isOpenNow = place.isOpenNow {
                    Text(isOpenNow ? "Open" : "Closed")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isOpenNow ? .green : .secondary)
                }
            }
            .font(.caption)
        }
        .padding(.leading, 14)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
