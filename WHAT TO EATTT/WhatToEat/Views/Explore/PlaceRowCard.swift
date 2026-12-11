import SwiftUI

struct PlaceRowCard: View {
    let place: PlaceDTO

    var body: some View {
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
                    if let count = place.ratingCount {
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
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
