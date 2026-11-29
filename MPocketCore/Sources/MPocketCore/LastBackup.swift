import Foundation

public enum LastBackup {
    public static func text(backedUpAt: Date, now: Date, calendar: Calendar = .deviceGregorian) -> String {
        let days = calendar.calendarDays(from: backedUpAt, to: now)
        if days == 0 {
            return "오늘"
        }
        let date = LocalDate(backedUpAt, calendar: calendar)
        let monthDay = "\(date.month)월 \(date.day)일"
        return days > 0 ? "\(monthDay) (\(days)일 전)" : monthDay
    }
}
