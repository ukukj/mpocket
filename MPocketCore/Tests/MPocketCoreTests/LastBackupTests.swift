import Foundation
import Testing
import MPocketCore

struct LastBackupTests {
    @Test func backupOnTheSameDayIsToday() throws {
        let backup = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 0, minute: 10)))
        let now = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 23, minute: 50)))
        #expect(LastBackup.text(backedUpAt: backup, now: now, calendar: seoul) == "오늘")
    }

    @Test func backupOnAnEarlierDayShowsDateAndCalendarDaysAgo() throws {
        let backup = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 15, hour: 23)))
        let now = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 1)))
        #expect(LastBackup.text(backedUpAt: backup, now: now, calendar: seoul) == "11월 15일 (3일 전)")
    }

    @Test func backupAfterNowShowsDateOnly() throws {
        let backup = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: 9)))
        let now = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 9)))
        #expect(LastBackup.text(backedUpAt: backup, now: now, calendar: seoul) == "11월 20일")
    }
}
