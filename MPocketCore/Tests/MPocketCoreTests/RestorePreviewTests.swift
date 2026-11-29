import Testing
import MPocketCore

struct RestorePreviewTests {
    @Test func restorePreview() {
        let a = rec(day(2026, 11, 3), 470_000)
        let b = rec(day(2026, 11, 15), 320_000, meso: 100)
        let c = rec(day(2026, 10, 21), 380_000, meso: 120)
        let d = rec(day(2026, 11, 9), 450_000, meso: 150)
        let e = rec(day(2026, 11, 18), 300_000)
        let preview = RestorePreview(current: [a, b, c, d], backup: [a, b, c, e])
        #expect(preview.removedCount == 1)
        #expect(preview.currentCount == 4)
        #expect(preview.backupCount == 4)
        #expect(preview.currentLastDate == day(2026, 11, 15))
        #expect(preview.backupLastDate == day(2026, 11, 18))
    }

    @Test func restorePreviewEmptyCurrent() {
        let preview = RestorePreview(current: [], backup: [rec(day(2026, 11, 15), 320_000)])
        #expect(preview.removedCount == 0)
        #expect(preview.currentCount == 0)
        #expect(preview.currentLastDate == nil)
        #expect(preview.backupCount == 1)
        #expect(preview.backupLastDate == day(2026, 11, 15))
    }

    @Test func restorePreviewEmptyBackup() {
        let current = [rec(day(2026, 11, 3), 470_000), rec(day(2026, 11, 9), 450_000)]
        let preview = RestorePreview(current: current, backup: [])
        #expect(preview.removedCount == 2)
        #expect(preview.backupCount == 0)
        #expect(preview.backupLastDate == nil)
    }

    @Test func removedMatchesByID() {
        let kept = rec(day(2026, 11, 3), 470_000)
        var edited = kept
        edited.amountWon = 500_000
        let preview = RestorePreview(current: [kept], backup: [edited])
        #expect(preview.removedCount == 0)
    }
}
