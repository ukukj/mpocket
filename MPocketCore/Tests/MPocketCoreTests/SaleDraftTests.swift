import Foundation
import Testing
import MPocketCore

struct SaleDraftTests {
    @Test func newDraftCannotSave() {
        let draft = SaleDraft(date: day(2026, 11, 18))
        #expect(draft.canSave == false)
        #expect(draft.makeRecord(id: UUID(), createdAt: Date()) == nil)
    }

    @Test func validAmountCanSave() {
        let draft = filledDraft(amount: "320,000")
        #expect(draft.amountWon == 320_000)
        #expect(draft.canSave == true)
    }

    @Test func amountWithNonDigitsCannotSave() {
        let draft = filledDraft(amount: "12.5")
        #expect(draft.amountWon == nil)
        #expect(draft.canSave == false)
    }

    @Test func emptyMesoIsOptional() {
        let draft = filledDraft(amount: "320,000", meso: "")
        #expect(draft.mesoInput == .empty)
        #expect(draft.canSave == true)
    }

    @Test func blankMesoCountsAsEmpty() {
        let draft = filledDraft(amount: "320,000", meso: "   ")
        #expect(draft.mesoInput == .empty)
        #expect(draft.canSave == true)
    }

    @Test func nonNumericMesoBlocksSave() {
        let draft = filledDraft(amount: "320,000", meso: "abc")
        #expect(draft.mesoInput == .invalid)
        #expect(draft.canSave == false)
        #expect(draft.makeRecord(id: UUID(), createdAt: Date()) == nil)
    }

    @Test func decimalMesoBlocksSave() {
        let draft = filledDraft(amount: "320,000", meso: "2.5")
        #expect(draft.mesoInput == .invalid)
        #expect(draft.canSave == false)
    }

    @Test func wholeMesoCanSave() {
        let draft = filledDraft(amount: "320,000", meso: "100")
        #expect(draft.mesoInput == .valid(100))
        #expect(draft.canSave == true)
    }

    @Test func previewShowsPerEokWithAmountAndMeso() {
        #expect(filledDraft(amount: "320,000", meso: "100").perEokPreview == 3200)
    }

    @Test func previewIsNilWithoutMeso() {
        #expect(filledDraft(amount: "320,000", meso: "").perEokPreview == nil)
    }

    @Test func previewIsNilWithoutAmount() {
        #expect(filledDraft(amount: "", meso: "100").perEokPreview == nil)
    }

    @Test func makeRecordUsesGivenIDAndCreatedAt() {
        let id = UUID()
        let created = Date(timeIntervalSince1970: 100)
        let expected = SaleRecord(
            id: id, date: day(2026, 11, 18), amountWon: 320_000, mesoEok: nil, createdAt: created
        )
        #expect(filledDraft(amount: "320,000").makeRecord(id: id, createdAt: created) == expected)
    }

    @Test func clearForNextKeepsDate() {
        var draft = filledDraft(amount: "320,000", meso: "100")
        draft.date = day(2026, 11, 9)
        draft.clearForNext()
        #expect(draft.date == day(2026, 11, 9))
        #expect(draft.amountText == "")
        #expect(draft.mesoText == "")
    }

    @Test func editingRecordWithMesoRoundTrips() {
        let record = rec(day(2026, 11, 9), 450_000, meso: 150)
        let draft = SaleDraft(record: record)
        #expect(draft.amountText == "450,000")
        #expect(draft.mesoText == "150")
        #expect(draft.makeRecord(id: record.id, createdAt: record.createdAt) == record)
    }

    @Test func editingRecordWithoutMesoRoundTrips() {
        let record = rec(day(2026, 11, 3), 470_000)
        let draft = SaleDraft(record: record)
        #expect(draft.mesoText == "")
        #expect(draft.makeRecord(id: record.id, createdAt: record.createdAt) == record)
    }

    @Test func amountInputGroupsDigitsByThree() {
        #expect(SaleDraft.formatAmountInput("320000") == "320,000")
        #expect(SaleDraft.formatAmountInput("") == "")
    }

    @Test func amountInputRegroupsMisplacedCommasAndSpaces() {
        #expect(SaleDraft.formatAmountInput("320,0001") == "3,200,001")
        #expect(SaleDraft.formatAmountInput(" 320 000 ") == "320,000")
    }

    @Test func amountInputDropsLeadingZeros() {
        #expect(SaleDraft.formatAmountInput("007") == "7")
    }

    @Test func amountInputGroupsDigitsBeyondIntRange() {
        #expect(SaleDraft.formatAmountInput("12345678901234567890") == "12,345,678,901,234,567,890")
    }

    @Test func amountInputWithOtherCharactersIsLeftAsTyped() {
        #expect(SaleDraft.formatAmountInput("12.5") == "12.5")
        #expect(SaleDraft.formatAmountInput("32만") == "32만")
        #expect(SaleDraft.formatAmountInput("32a0") == "32a0")
    }
}

private func filledDraft(amount: String, meso: String = "") -> SaleDraft {
    var draft = SaleDraft(date: day(2026, 11, 18))
    draft.amountText = amount
    draft.mesoText = meso
    return draft
}
