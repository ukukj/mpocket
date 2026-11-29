import Foundation

public struct MonthSection: Identifiable, Equatable, Sendable {
    public let year: Int
    public let month: Int
    public let totalWon: Int
    public let records: [SaleRecord]

    public var id: Int {
        year * 100 + month
    }

    public static func group(_ records: [SaleRecord]) -> [MonthSection] {
        let newestFirst = records.sorted { ($0.date, $0.createdAt) > ($1.date, $1.createdAt) }
        return Dictionary(grouping: newestFirst) { $0.date.year * 100 + $0.date.month }
            .sorted { $0.key > $1.key }
            .map { MonthSection(records: $0.value) }
    }

    public func title(currentYear: Int) -> String {
        year == currentYear ? "\(month)월" : "\(year)년 \(month)월"
    }

    private init(records: [SaleRecord]) {
        year = records[0].date.year
        month = records[0].date.month
        totalWon = records.reduce(0) { $0 + $1.amountWon }
        self.records = records
    }
}

public enum BarScale {
    public static func fractions(_ values: [Int]) -> [Double] {
        guard let top = values.max(), top > 0 else {
            return values.map { _ in 0 }
        }
        return values.map { Double($0) / Double(top) }
    }
}
