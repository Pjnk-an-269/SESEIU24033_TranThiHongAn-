import SwiftUI

@MainActor
struct AddExternalMealView: View {
    let profileID: UUID
    let date: Date

    init(profileID: UUID, date: Date = .now) {
        self.profileID = profileID
        self.date = date
    }

    var body: some View {
        NavigationStack {
            MealLogFormView(profileID: profileID, initialDate: date)
        }
    }
}
