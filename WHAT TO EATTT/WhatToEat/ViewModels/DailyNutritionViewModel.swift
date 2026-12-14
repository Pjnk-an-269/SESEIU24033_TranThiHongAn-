import Foundation
import Observation

@MainActor
@Observable
final class DailyNutritionViewModel {
    var selectedDate = Calendar.current.startOfDay(for: .now)

    func defaultEntryDate(now: Date = .now, calendar: Calendar = .current) -> Date {
        let day = calendar.dateComponents([.year, .month, .day], from: selectedDate)
        let time = calendar.dateComponents([.hour, .minute], from: now)
        return calendar.date(from: DateComponents(
            year: day.year,
            month: day.month,
            day: day.day,
            hour: time.hour,
            minute: time.minute
        )) ?? selectedDate
    }

    func summary(logs: [DailyLog], profile: UserProfile?) -> DailyNutritionSummary {
        NutritionCalculator.summary(logs: logs, profile: profile, for: selectedDate)
    }

    func logs(_ logs: [DailyLog], for mealTime: MealTime, profile: UserProfile?) -> [DailyLog] {
        guard let profile else { return [] }
        return logs
            .filter {
                $0.userID == profile.id
                    && $0.mealTime == mealTime
                    && Calendar.current.isDate($0.date, inSameDayAs: selectedDate)
            }
            .sorted { $0.date < $1.date }
    }
}
