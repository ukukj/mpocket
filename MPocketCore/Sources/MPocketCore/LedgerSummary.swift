import Foundation

public struct LedgerSummary: Equatable, Sendable {
    public let today: LocalDate
    public let thisMonthWon: Int
    public let thisMonthCount: Int
    public let thisMonthMesoEok: Int
    public let thisMonthAveragePerEokWon: Int?
    public let thisYearWon: Int
    public let lastYearWon: Int
    public let totalWon: Int
    public let monthlyWon: [Int]
    public let bestMonth: Int?

    public init(records: [SaleRecord], today: LocalDate) {
        let thisYear = records.filter { $0.date.year == today.year }
        let thisMonth = thisYear.filter { $0.date.month == today.month }
        var monthly = Array(repeating: 0, count: 12)
        for record in thisYear {
            monthly[record.date.month - 1] += record.amountWon
        }
        let best = monthly.max() ?? 0

        self.today = today
        thisMonthWon = Self.sum(thisMonth)
        thisMonthCount = thisMonth.count
        thisMonthMesoEok = thisMonth.reduce(0) { $0 + ($1.mesoEok ?? 0) }
        thisMonthAveragePerEokWon = Pricing.averagePerEokWon(thisMonth)
        thisYearWon = Self.sum(thisYear)
        lastYearWon = Self.sum(records.filter { $0.date.year == today.year - 1 })
        totalWon = Self.sum(records)
        monthlyWon = monthly
        bestMonth = best > 0 ? monthly.firstIndex(of: best).map { $0 + 1 } : nil
    }

    private static func sum(_ records: [SaleRecord]) -> Int {
        records.reduce(0) { $0 + $1.amountWon }
    }
}
