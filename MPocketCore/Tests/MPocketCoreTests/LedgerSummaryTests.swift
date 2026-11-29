import Testing
import MPocketCore

struct LedgerSummaryTests {
    @Test func summarizesThisMonthThisYearLastYearAndTotal() {
        let records = [
            rec(day(2025, 12, 20), 500_000),
            rec(day(2026, 10, 28), 600_000, meso: 200),
            rec(day(2026, 10, 21), 380_000, meso: 120),
            rec(day(2026, 11, 3), 470_000),
            rec(day(2026, 11, 9), 450_000, meso: 150),
            rec(day(2026, 11, 15), 320_000, meso: 100)
        ]
        let summary = LedgerSummary(records: records, today: day(2026, 11, 18))
        #expect(summary.thisMonthWon == 1_240_000)
        #expect(summary.thisMonthCount == 3)
        #expect(summary.thisMonthMesoEok == 250)
        #expect(summary.thisMonthAveragePerEokWon == 3080)
        #expect(summary.thisYearWon == 2_220_000)
        #expect(summary.lastYearWon == 500_000)
        #expect(summary.totalWon == 2_720_000)
        #expect(summary.monthlyWon == [0, 0, 0, 0, 0, 0, 0, 0, 0, 980_000, 1_240_000, 0])
        #expect(summary.bestMonth == 11)
        #expect(summary.today == day(2026, 11, 18))
    }

    @Test func newYearMovesLastYearsRecordsOutOfThisYear() {
        let records = [
            rec(day(2026, 10, 21), 380_000, meso: 120),
            rec(day(2026, 11, 15), 320_000, meso: 100)
        ]
        let summary = LedgerSummary(records: records, today: day(2027, 1, 3))
        #expect(summary.thisMonthWon == 0)
        #expect(summary.thisYearWon == 0)
        #expect(summary.lastYearWon == 700_000)
        #expect(summary.monthlyWon == [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
        #expect(summary.bestMonth == nil)
        #expect(summary.thisMonthAveragePerEokWon == nil)
    }

    @Test func recordsFromTwoYearsAgoAreNotLastYear() {
        let records = [
            rec(day(2025, 12, 20), 500_000),
            rec(day(2026, 11, 15), 320_000)
        ]
        #expect(LedgerSummary(records: records, today: day(2027, 1, 3)).lastYearWon == 320_000)
    }

    @Test func totalIncludesRecordsFromEveryYear() {
        let records = [
            rec(day(2025, 12, 20), 500_000),
            rec(day(2026, 11, 15), 320_000)
        ]
        #expect(LedgerSummary(records: records, today: day(2027, 1, 3)).totalWon == 820_000)
    }

    @Test func thisMonthNeedsSameYear() {
        let summary = LedgerSummary(records: [rec(day(2025, 11, 20), 100_000, meso: 10)], today: day(2026, 11, 18))
        #expect(summary.thisMonthWon == 0)
        #expect(summary.thisMonthCount == 0)
        #expect(summary.thisMonthMesoEok == 0)
        #expect(summary.thisMonthAveragePerEokWon == nil)
        #expect(summary.lastYearWon == 100_000)
    }

    @Test func emptyRecordsSummarizeToZeroAndNoBestMonth() {
        let summary = LedgerSummary(records: [], today: day(2026, 11, 18))
        #expect(summary.thisMonthWon == 0)
        #expect(summary.thisMonthCount == 0)
        #expect(summary.thisMonthMesoEok == 0)
        #expect(summary.thisYearWon == 0)
        #expect(summary.lastYearWon == 0)
        #expect(summary.totalWon == 0)
        #expect(summary.monthlyWon == [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
        #expect(summary.bestMonth == nil)
        #expect(summary.thisMonthAveragePerEokWon == nil)
    }

    @Test func bestMonthTieGoesToEarlierMonth() {
        let records = [
            rec(day(2026, 5, 10), 300_000),
            rec(day(2026, 1, 10), 100_000),
            rec(day(2026, 3, 10), 300_000)
        ]
        #expect(LedgerSummary(records: records, today: day(2026, 11, 18)).bestMonth == 3)
    }
}
