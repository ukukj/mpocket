import Foundation
import Testing
import MPocketCore

@Suite(.serialized)
struct LocalDateTests {
    @Test func localDateFromDate() throws {
        let lateNight = try #require(ISO8601DateFormatter().date(from: "2026-11-18T23:30:00+09:00"))
        #expect(LocalDate(lateNight, calendar: seoul) == day(2026, 11, 18))
    }

    @Test func calendarDecidesDay() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let earlyMorning = try #require(ISO8601DateFormatter().date(from: "2026-11-18T00:30:00+09:00"))
        #expect(LocalDate(earlyMorning, calendar: seoul) == day(2026, 11, 18))
        #expect(LocalDate(earlyMorning, calendar: utc) == day(2026, 11, 17))
    }

    @Test func impossibleDateCannotBeMade() {
        #expect(LocalDate(year: 2026, month: 13, day: 1) == nil)
        #expect(LocalDate(year: 2026, month: 0, day: 1) == nil)
        #expect(LocalDate(year: 2026, month: 2, day: 29) == nil)
    }

    @Test func leapDayCanBeMade() {
        #expect(LocalDate(year: 2028, month: 2, day: 29)?.isoString == "2028-02-29")
    }

    @Test func deviceGregorianIsGregorian() {
        #expect(Calendar.deviceGregorian.identifier == .gregorian)
    }

    @Test func deviceGregorianFollowsSystemTimeZoneChanges() {
        defer { setSystemTimeZone(nil) }
        setSystemTimeZone("Europe/London")
        #expect(Calendar.deviceGregorian.timeZone.identifier == "Europe/London")
        setSystemTimeZone("America/New_York")
        #expect(Calendar.deviceGregorian.timeZone.identifier == "America/New_York")
    }

    @Test func weekday() {
        #expect(day(2026, 11, 18).weekdayKorean == "수")
        #expect(day(2026, 11, 15).weekdayKorean == "일")
    }

    @Test func shortTextAddsYearOnlyOutsideCurrentYear() {
        #expect(day(2026, 11, 15).shortText(currentYear: 2026) == "11/15")
        #expect(day(2025, 12, 20).shortText(currentYear: 2026) == "2025/12/20")
    }

    @Test func isoRoundTrip() {
        #expect(day(2026, 11, 18).isoString == "2026-11-18")
        #expect(LocalDate(isoString: "2026-11-18") == day(2026, 11, 18))
        #expect(LocalDate(isoString: "2026-02-30") == nil)
        #expect(LocalDate(isoString: "abc") == nil)
    }

    @Test func codableIsString() throws {
        let encoded = try JSONEncoder().encode(day(2026, 11, 18))
        #expect(String(decoding: encoded, as: UTF8.self) == "\"2026-11-18\"")
        #expect(try JSONDecoder().decode(LocalDate.self, from: encoded) == day(2026, 11, 18))
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(LocalDate.self, from: Data("\"2026-02-30\"".utf8))
        }
    }

    @Test func ordering() {
        #expect(day(2026, 1, 31) < day(2026, 2, 1))
    }
}

private func setSystemTimeZone(_ identifier: String?) {
    if let identifier {
        setenv("TZ", identifier, 1)
    } else {
        unsetenv("TZ")
    }
    NSTimeZone.resetSystemTimeZone()
}
