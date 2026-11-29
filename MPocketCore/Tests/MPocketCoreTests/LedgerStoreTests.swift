import Foundation
import SwiftData
import Testing
import MPocketCore

@MainActor
struct LedgerStoreTests {
    let container: ModelContainer
    let store: LedgerStore

    init() throws {
        container = try ModelContainer(for: Sale.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = LedgerStore(context: ModelContext(container))
    }

    func savedRecords() throws -> [SaleRecord] {
        try LedgerStore(context: ModelContext(container)).allRecords()
    }

    @Test func modelRoundTripKeepsFieldsAndFractionalSeconds() {
        let withoutMeso = rec(day(2026, 11, 15), 320_000, created: 1_763_190_000.123_456)
        let withMeso = rec(day(2025, 12, 3), 450_000, meso: 150, created: 1_762_650_000.5)
        #expect(Sale(record: withoutMeso).record == withoutMeso)
        #expect(Sale(record: withMeso).record == withMeso)
    }

    @Test func addedRecordsReadBackOldestFirstAndSameDayByCreatedAt() throws {
        let laterDay = rec(day(2026, 11, 15), 320_000, meso: 100, created: 10)
        let earlierDay = rec(day(2026, 11, 3), 470_000, created: 20)
        let lastYear = rec(day(2025, 12, 20), 500_000, created: 30)
        let sameDayEarlier = rec(day(2026, 11, 15), 450_000, meso: 150, created: 5)
        try store.add(laterDay)
        try store.add(earlierDay)
        try store.add(lastYear)
        try store.add(sameDayEarlier)
        let expected = [lastYear, earlierDay, sameDayEarlier, laterDay]
        #expect(try store.allRecords() == expected)
        #expect(try savedRecords() == expected)
    }

    @Test func updateKeepsCreatedAt() throws {
        let original = rec(day(2026, 11, 9), 450_000, meso: 150, created: 100)
        let other = rec(day(2026, 11, 15), 320_000, meso: 100, created: 50)
        try store.add(original)
        try store.add(other)
        try store.update(rec(day(2025, 10, 28), 600_000, created: 999, id: original.id))
        let expected = rec(day(2025, 10, 28), 600_000, created: 100, id: original.id)
        #expect(try store.allRecords() == [expected, other])
        #expect(try savedRecords() == [expected, other])
    }

    @Test func updateUnknownThrowsNotFoundAndKeepsRecords() throws {
        let existing = rec(day(2026, 11, 3), 470_000)
        try store.add(existing)
        let unknown = rec(day(2026, 11, 3), 999_000)
        #expect(throws: LedgerStoreError.notFound(unknown.id)) {
            try store.update(unknown)
        }
        #expect(try store.allRecords() == [existing])
        #expect(try savedRecords() == [existing])
    }

    @Test func deleteRemovesOnlyThatRecord() throws {
        let gone = rec(day(2026, 11, 3), 470_000)
        let kept = rec(day(2026, 11, 9), 450_000, meso: 150)
        try store.add(gone)
        try store.add(kept)
        try store.delete(id: gone.id)
        #expect(try store.allRecords() == [kept])
        #expect(try savedRecords() == [kept])
    }

    @Test func deleteUnknownThrowsNotFound() throws {
        let kept = rec(day(2026, 11, 9), 450_000, meso: 150)
        try store.add(kept)
        let unknownID = UUID()
        #expect(throws: LedgerStoreError.notFound(unknownID)) {
            try store.delete(id: unknownID)
        }
        #expect(try savedRecords() == [kept])
    }

    @Test func replaceAllSwapsEveryRecord() throws {
        try store.add(rec(day(2026, 11, 3), 470_000))
        try store.add(rec(day(2026, 11, 9), 450_000, meso: 150))
        try store.add(rec(day(2026, 11, 15), 320_000, meso: 100))
        let x = rec(day(2026, 10, 21), 380_000, meso: 120, created: 1_761_000_000.25)
        let y = rec(day(2026, 11, 18), 300_000, created: 1_763_430_000.987_654_3)
        try store.replaceAll(with: [x, y])
        #expect(try store.allRecords() == [x, y])
        #expect(try savedRecords() == [x, y])
    }

    @Test func replaceAllWithOverlappingIDsTakesBackupValues() throws {
        let a = rec(day(2026, 11, 3), 470_000, created: 10)
        let b = rec(day(2026, 11, 9), 450_000, meso: 150, created: 20)
        try store.add(a)
        try store.add(b)
        let editedA = rec(day(2026, 11, 3), 500_000, created: 10, id: a.id)
        let e = rec(day(2026, 11, 18), 300_000, created: 30)
        try store.replaceAll(with: [editedA, e])
        #expect(try store.allRecords() == [editedA, e])
        #expect(try savedRecords() == [editedA, e])
    }

    @Test(arguments: FailedWrite.allCases)
    func failedWriteThrowsTheSaveError(_ write: FailedWrite) throws {
        let fixture = try ReadOnlyLedger()
        let error = #expect(throws: CocoaError.self) {
            try write.run(on: fixture.store, existing: fixture.a)
        }
        #expect(error?.code == .fileWriteNoPermission)
    }

    @Test(arguments: FailedWrite.allCases)
    func failedWriteLeavesSalesFetchedBeforeUnchanged(_ write: FailedWrite) throws {
        let fixture = try ReadOnlyLedger()
        _ = try? write.run(on: fixture.store, existing: fixture.a)
        #expect(fixture.fetchedBefore.map(\.record) == [fixture.a, fixture.b])
    }

    @Test(arguments: FailedWrite.allCases)
    func failedWriteLeavesNextFetchUnchanged(_ write: FailedWrite) throws {
        let fixture = try ReadOnlyLedger()
        _ = try? write.run(on: fixture.store, existing: fixture.a)
        #expect(try fixture.store.allRecords() == [fixture.a, fixture.b])
    }

    @Test(arguments: FailedWrite.allCases)
    func failedWriteSavesNothing(_ write: FailedWrite) throws {
        let fixture = try ReadOnlyLedger()
        _ = try? write.run(on: fixture.store, existing: fixture.a)
        #expect(try LedgerStore(context: ModelContext(fixture.container)).allRecords() == [fixture.a, fixture.b])
    }

    enum FailedWrite: CaseIterable {
        case replaceAll
        case update
        case add
        case delete

        @MainActor
        func run(on store: LedgerStore, existing: SaleRecord) throws {
            switch self {
            case .replaceAll:
                try store.replaceAll(with: [rec(day(2026, 11, 18), 300_000)])
            case .update:
                var edited = existing
                edited.amountWon = 999_000
                try store.update(edited)
            case .add:
                try store.add(rec(day(2026, 11, 18), 300_000))
            case .delete:
                try store.delete(id: existing.id)
            }
        }
    }
}

@MainActor
private final class ReadOnlyLedger {
    let a = rec(day(2026, 11, 3), 470_000, created: 10)
    let b = rec(day(2026, 11, 9), 450_000, meso: 150, created: 20)
    let container: ModelContainer
    let fetchedBefore: [Sale]
    let store: LedgerStore
    private let directory: URL

    init() throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("ledger.store")
        let writable = try ModelContainer(for: Sale.self, configurations: ModelConfiguration(url: url))
        try withExtendedLifetime(writable) { [a, b] () throws in
            try LedgerStore(context: ModelContext(writable)).replaceAll(with: [a, b])
        }
        container = try ModelContainer(for: Sale.self, configurations: ModelConfiguration(url: url, allowsSave: false))
        let context = ModelContext(container)
        fetchedBefore = try context.fetch(FetchDescriptor<Sale>(sortBy: [SortDescriptor(\.day)]))
        store = LedgerStore(context: context)
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }
}
