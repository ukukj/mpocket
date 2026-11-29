import Foundation

public struct SaleRecord: Identifiable, Hashable, Codable, Sendable {
    public var id: UUID
    public var date: LocalDate
    public var amountWon: Int
    public var mesoEok: Int?
    public var createdAt: Date

    public init(id: UUID, date: LocalDate, amountWon: Int, mesoEok: Int?, createdAt: Date) {
        self.id = id
        self.date = date
        self.amountWon = amountWon
        self.mesoEok = mesoEok
        self.createdAt = createdAt
    }

    public var perEokWon: Int? {
        Pricing.perEokWon(amountWon: amountWon, mesoEok: mesoEok)
    }
}
