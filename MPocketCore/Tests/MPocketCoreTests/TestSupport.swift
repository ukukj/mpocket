import Foundation
import MPocketCore

let seoul: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Seoul")!; return c }()
func day(_ y: Int, _ m: Int, _ d: Int) -> LocalDate { LocalDate(year: y, month: m, day: d)! }
func rec(_ date: LocalDate, _ won: Int, meso: Int? = nil, created: TimeInterval = 0, id: UUID = UUID()) -> SaleRecord {
    SaleRecord(id: id, date: date, amountWon: won, mesoEok: meso, createdAt: Date(timeIntervalSince1970: created))
}
