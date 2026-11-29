import Foundation

public enum Pricing {
    public static func perEokWon(amountWon: Int, mesoEok: Int?) -> Int? {
        guard let eok = mesoEok, eok > 0 else {
            return nil
        }
        return (amountWon * 2 + eok) / (2 * eok)
    }

    public static func averagePerEokWon(_ records: [SaleRecord]) -> Int? {
        let priced = records.filter { ($0.mesoEok ?? 0) > 0 }
        let won = priced.reduce(0) { $0 + $1.amountWon }
        let eok = priced.reduce(0) { $0 + ($1.mesoEok ?? 0) }
        return perEokWon(amountWon: won, mesoEok: eok)
    }
}
