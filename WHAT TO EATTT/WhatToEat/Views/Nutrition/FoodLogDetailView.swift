import SwiftUI

@MainActor
struct FoodLogDetailView: View {
    let log: DailyLog

    var body: some View {
        NavigationStack {
            MealLogFormView(profileID: log.userID, initialDate: log.date, editingLog: log)
        }
    }
}
