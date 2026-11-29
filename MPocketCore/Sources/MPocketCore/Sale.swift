import Foundation
import SwiftData

@Model
public final class Sale {
    @Attribute(.unique) public private(set) var id: UUID
    public internal(set) var year: Int
    public internal(set) var month: Int
    public internal(set) var day: Int
    public internal(set) var amountWon: Int
    public internal(set) var mesoEok: Int?
    public private(set) var createdAt: Date

    public init(record: SaleRecord) {
        id = record.id
        year = record.date.year
        month = record.date.month
        day = record.date.day
        amountWon = record.amountWon
        mesoEok = record.mesoEok
        createdAt = record.createdAt
    }

    public var record: SaleRecord {
        SaleRecord(
            id: id, date: LocalDate(year: year, month: month, day: day)!, amountWon: amountWon, mesoEok: mesoEok,
            createdAt: createdAt
        )
    }
}
