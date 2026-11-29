import Testing
import MPocketCore

struct FormattingTests {
    @Test func wonFullGroupsThousands() {
        #expect(Won.full(1_240_000) == "1,240,000원")
        #expect(Won.full(0) == "0원")
    }

    @Test func wonCompactFloorsToManFromTenThousand() {
        #expect(Won.compact(10_000) == "1만")
        #expect(Won.compact(1_240_000) == "124만")
        #expect(Won.compact(14_800_000) == "1,480만")
        #expect(Won.compact(14_859_999) == "1,485만")
    }

    @Test func wonCompactKeepsWonBelowTenThousand() {
        #expect(Won.compact(9_999) == "9,999원")
        #expect(Won.compact(0) == "0원")
    }

    @Test func wonParseAcceptsCommasSpacesAndUnit() {
        #expect(Won.parse("320,000") == 320_000)
        #expect(Won.parse("320000원") == 320_000)
        #expect(Won.parse(" 320000 ") == 320_000)
    }

    @Test func wonParseRejectsEmptyZeroNegativeDecimalAndText() {
        #expect(Won.parse("") == nil)
        #expect(Won.parse("0") == nil)
        #expect(Won.parse("-5") == nil)
        #expect(Won.parse("3.5") == nil)
        #expect(Won.parse("abc") == nil)
    }

    @Test func wonParseCapsAtNinetyNineEok() {
        #expect(Won.parse("9,999,999,999") == 9_999_999_999)
        #expect(Won.parse("10,000,000,000") == nil)
        #expect(Won.parse("99999999999999999999") == nil)
    }

    @Test func mesoTextGroupsThousands() {
        #expect(Meso.eokText(100) == "100억")
        #expect(Meso.eokText(1_000) == "1,000억")
        #expect(Meso.eokNumber(1_000) == "1,000")
    }

    @Test func mesoParseAcceptsCommasSpacesAndUnit() {
        #expect(Meso.parseEok("100") == 100)
        #expect(Meso.parseEok("1,000") == 1_000)
        #expect(Meso.parseEok("100억") == 100)
        #expect(Meso.parseEok(" 100 ") == 100)
    }

    @Test func mesoParseRejectsEmptyZeroNegativeDecimalAndBareUnit() {
        #expect(Meso.parseEok("") == nil)
        #expect(Meso.parseEok("0") == nil)
        #expect(Meso.parseEok("-3") == nil)
        #expect(Meso.parseEok("2.5") == nil)
        #expect(Meso.parseEok("억") == nil)
    }

    @Test func mesoParseCapsAtMaxEok() {
        #expect(Meso.parseEok("9,999,999") == 9_999_999)
        #expect(Meso.parseEok("10,000,000") == nil)
    }
}
