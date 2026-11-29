import CoreData
import Foundation
import SwiftData
import Testing
import MPocketCore

@MainActor
struct StoreMigrationTests {
    static let newestFixture = "sale-v1"
    static let newestModelDigest = "3/33IPSZmdYrJqtHaJoFHowfsUfPO8mwFif0QTi1NzNK4SOkmm61SF8ba8ZjDLte5fQD9vu80REYHsWywn4Iaw=="

    @Test func storeSavedByFirstModelOpensWithEveryRecordUnchanged() throws {
        let fixture = try FixtureCopy("sale-v1")

        let container = try ModelContainer(for: Sale.self, configurations: ModelConfiguration(url: fixture.url))
        let records = try LedgerStore(context: ModelContext(container)).allRecords()

        #expect(records == [
            rec(day(2024, 2, 29), 9_999_999_999, meso: 9_999_999, created: 1_709_164_800,
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000004")!),
            rec(day(2025, 12, 3), 450_000, meso: 150, created: 1_762_650_000.5,
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!),
            rec(day(2026, 11, 15), 450_000, meso: 150, created: 1_763_100_000.25,
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000003")!),
            rec(day(2026, 11, 15), 320_000, created: 1_763_190_000.123_456,
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000002")!)
        ])
    }

    @Test func newestFixtureWasSavedByTheModelOfItsDigest() throws {
        let fixture = try FixtureCopy(Self.newestFixture)

        let saved = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: fixture.url)

        #expect(
            saved["NSStoreModelVersionHashesDigest"] as? String == Self.newestModelDigest,
            "\(Self.newestFixture).store 가 newestModelDigest 의 모델로 저장된 파일이 아님. 이 체크아웃의 바뀐 모델로 다시 만들 것."
        )
    }

    @Test func currentModelIsTheModelOfTheNewestFixture() throws {
        let fixture = try FixtureCopy(Self.newestFixture)

        let container = try ModelContainer(for: Sale.self, configurations: ModelConfiguration(url: fixture.url))
        let opened = try withExtendedLifetime(container) {
            try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: fixture.url)
        }

        #expect(
            opened["NSStoreModelVersionHashesDigest"] as? String == Self.newestModelDigest,
            """
            Sale 모델이 \(Self.newestFixture) 와 달라짐. 이 체크아웃의 바뀐 모델로, 새 칸에도 값을 넣은 기록으로 \
            WAL 을 합친 새 버전 .store 를 Fixtures 에 추가하고 그 기대값 테스트를 더한 뒤 \
            newestFixture·newestModelDigest 를 새 파일과 새 해시로 바꿀 것. 이전 .store 와 그 테스트는 남길 것.
            """
        )
    }
}

@MainActor
private final class FixtureCopy {
    let url: URL
    private let directory: URL

    init(_ name: String) throws {
        let fixture = try #require(
            Bundle.module.url(forResource: name, withExtension: "store", subdirectory: "Fixtures")
        )
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent(fixture.lastPathComponent)
        try FileManager.default.copyItem(at: fixture, to: url)
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }
}
