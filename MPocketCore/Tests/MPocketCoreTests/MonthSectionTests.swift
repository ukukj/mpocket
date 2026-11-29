import Testing
import MPocketCore

struct MonthSectionTests {
    @Test func groupsByMonthNewestFirstWithTotals() throws {
        let records = [
            rec(day(2025, 12, 20), 500_000),
            rec(day(2026, 10, 28), 600_000, meso: 200),
            rec(day(2026, 11, 3), 470_000),
            rec(day(2026, 11, 15), 320_000, meso: 100),
            rec(day(2026, 10, 21), 380_000, meso: 120),
            rec(day(2026, 11, 9), 450_000, meso: 150)
        ]
        let sections = MonthSection.group(records)
        #expect(sections.map(\.id) == [202611, 202610, 202512])
        #expect(sections.map(\.totalWon) == [1_240_000, 980_000, 500_000])
        let november = try #require(sections.first { $0.id == 202611 })
        #expect(november.records.map(\.date) == [day(2026, 11, 15), day(2026, 11, 9), day(2026, 11, 3)])
    }

    @Test func sameDayPutsLaterCreatedFirst() throws {
        let older = rec(day(2026, 11, 15), 100_000, created: 10)
        let newer = rec(day(2026, 11, 15), 200_000, created: 20)
        let section = try #require(MonthSection.group([older, newer]).first)
        #expect(section.records == [newer, older])
    }

    @Test func titleAddsYearOnlyOutsideCurrentYear() throws {
        let sections = MonthSection.group([rec(day(2026, 11, 3), 470_000), rec(day(2025, 12, 20), 500_000)])
        let november = try #require(sections.first { $0.id == 202611 })
        let december = try #require(sections.first { $0.id == 202512 })
        #expect(november.title(currentYear: 2026) == "11월")
        #expect(december.title(currentYear: 2026) == "2025년 12월")
    }

    @Test func barFractionsScaleToLargestValue() {
        #expect(BarScale.fractions([0, 50, 100]) == [0, 0.5, 1])
    }

    @Test func barFractionsAreZeroWhenAllZero() {
        #expect(BarScale.fractions([0, 0]) == [0, 0])
    }
}
