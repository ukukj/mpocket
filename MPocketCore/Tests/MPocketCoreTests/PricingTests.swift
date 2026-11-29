import Testing
import MPocketCore

struct PricingTests {
    @Test func perEokRoundsToNearestWon() {
        #expect(Pricing.perEokWon(amountWon: 320_000, mesoEok: 100) == 3200)
        #expect(Pricing.perEokWon(amountWon: 380_000, mesoEok: 120) == 3167)
        #expect(Pricing.perEokWon(amountWon: 100, mesoEok: 3) == 33)
    }

    @Test func perEokRoundsExactHalfUp() {
        #expect(Pricing.perEokWon(amountWon: 5, mesoEok: 2) == 3)
        #expect(Pricing.perEokWon(amountWon: 350, mesoEok: 100) == 4)
    }

    @Test func perEokIsNilWithoutMeso() {
        #expect(Pricing.perEokWon(amountWon: 320_000, mesoEok: nil) == nil)
        #expect(Pricing.perEokWon(amountWon: 320_000, mesoEok: 0) == nil)
    }

    @Test func recordPerEokUsesItsAmountAndMeso() {
        #expect(rec(day(2026, 11, 18), 380_000, meso: 120).perEokWon == 3167)
    }

    @Test func averagePerEokDividesSumsOfRecordsWithMesoOnly() {
        let records = [
            rec(day(2026, 11, 3), 320_000, meso: 100),
            rec(day(2026, 11, 10), 450_000, meso: 150),
            rec(day(2026, 11, 18), 470_000)
        ]
        #expect(Pricing.averagePerEokWon(records) == 3080)
    }

    @Test func averagePerEokIsNilWithoutRecordsWithMeso() {
        #expect(Pricing.averagePerEokWon([rec(day(2026, 11, 18), 470_000)]) == nil)
        #expect(Pricing.averagePerEokWon([]) == nil)
    }
}
