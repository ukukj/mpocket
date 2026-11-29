import Foundation
import Testing
import MPocketCore

struct BackupTests {
    @Test func exportedBackupDecodesToSameRecordsWithFractionalSeconds() throws {
        let records = [
            rec(day(2026, 11, 15), 320_000, meso: 100, created: 1_763_190_000.123_456),
            rec(day(2026, 11, 9), 450_000, created: 1_762_650_000.5),
            rec(day(2025, 12, 20), 500_000, meso: 150, created: 1_766_200_000.987_654_3)
        ]
        let exportedAt = Date(timeIntervalSince1970: 1_763_430_000.25)
        let file = try BackupCodec.decode(BackupCodec.encode(records, exportedAt: exportedAt))
        #expect(file.records == records)
        #expect(file.exportedAt == exportedAt)
        #expect(file.formatVersion == 1)
        #expect(BackupCodec.currentVersion == 1)
    }

    @Test func exportedJSONIsReadableWithSortedKeys() throws {
        let data = try BackupCodec.encode([rec(day(2026, 11, 15), 320_000, meso: 100)], exportedAt: Date())
        let text = String(decoding: data, as: UTF8.self)
        #expect(text.contains("\"date\" : \"2026-11-15\""))
        let exportedAt = try #require(text.range(of: "\"exportedAt\""))
        let formatVersion = try #require(text.range(of: "\"formatVersion\""))
        #expect(exportedAt.lowerBound < formatVersion.lowerBound)
    }

    @Test func handWrittenV1Decodes() throws {
        let file = try BackupCodec.decode(rawBackup())
        #expect(file.formatVersion == 1)
        #expect(file.exportedAt == Date(timeIntervalSinceReferenceDate: 0))
        #expect(file.records == [
            SaleRecord(
                id: fixedID, date: day(2026, 11, 15), amountWon: 320_000, mesoEok: 100,
                createdAt: Date(timeIntervalSinceReferenceDate: 0.5)
            )
        ])
    }

    @Test func oldV1WithRemovedMemoFieldStillDecodes() throws {
        let data = Data("""
            {"formatVersion": 1, "exportedAt": 0, "records": [
                {"id": "\(fixedID.uuidString)", "date": "2026-11-15", "amountWon": 320000, "mesoEok": 100,
                 "memo": "메모", "createdAt": 0.5}
            ]}
            """.utf8)
        let file = try BackupCodec.decode(data)
        #expect(file.records.map(\.id) == [fixedID])
    }

    @Test func nonJSONIsUnreadable() {
        #expect(throws: BackupError.unreadable) {
            try BackupCodec.decode(Data("hello".utf8))
        }
    }

    @Test func wrongShapesAreUnreadable() {
        #expect(throws: BackupError.unreadable) {
            try BackupCodec.decode(Data())
        }
        #expect(throws: BackupError.unreadable) {
            try BackupCodec.decode(Data(#"{"formatVersion": 1, "exportedAt": 0}"#.utf8))
        }
        #expect(throws: BackupError.unreadable) {
            try BackupCodec.decode(Data(#"{"exportedAt": 0, "records": []}"#.utf8))
        }
        #expect(throws: BackupError.unreadable) {
            try BackupCodec.decode(rawBackup(date: "2026-02-30"))
        }
    }

    @Test func futureVersionIsUnsupportedEvenWithUnknownRecordShape() {
        #expect(throws: BackupError.unsupportedVersion(2)) {
            try BackupCodec.decode(rawBackup(version: 2))
        }
        #expect(throws: BackupError.unsupportedVersion(2)) {
            try BackupCodec.decode(Data(#"{"formatVersion": 2, "items": [{"won": "320000"}]}"#.utf8))
        }
    }

    @Test func zeroAmountIsInvalid() throws {
        let zeroWon = rec(day(2026, 11, 15), 0)
        #expect(throws: BackupError.invalidRecord(zeroWon.id)) {
            try BackupCodec.decode(BackupCodec.encode([rec(day(2026, 11, 9), 450_000), zeroWon], exportedAt: Date()))
        }
    }

    @Test func negativeAmountIsInvalid() throws {
        let negativeWon = rec(day(2026, 11, 15), -1)
        #expect(throws: BackupError.invalidRecord(negativeWon.id)) {
            try BackupCodec.decode(BackupCodec.encode([negativeWon], exportedAt: Date()))
        }
    }

    @Test func zeroMesoIsInvalid() throws {
        let zeroMeso = rec(day(2026, 11, 15), 320_000, meso: 0)
        #expect(throws: BackupError.invalidRecord(zeroMeso.id)) {
            try BackupCodec.decode(BackupCodec.encode([zeroMeso], exportedAt: Date()))
        }
    }

    @Test func amountOverNinetyNineEokIsInvalid() throws {
        let overWon = rec(day(2026, 11, 15), 10_000_000_000)
        #expect(throws: BackupError.invalidRecord(overWon.id)) {
            try BackupCodec.decode(BackupCodec.encode([overWon], exportedAt: Date()))
        }
    }

    @Test func mesoOverMaxEokIsInvalid() throws {
        let overMeso = rec(day(2026, 11, 15), 320_000, meso: 10_000_000)
        #expect(throws: BackupError.invalidRecord(overMeso.id)) {
            try BackupCodec.decode(BackupCodec.encode([overMeso], exportedAt: Date()))
        }
    }

    @Test func valuesAtTheCapsAreValid() throws {
        let edges = [rec(day(2026, 11, 15), 9_999_999_999, meso: 9_999_999), rec(day(2026, 11, 15), 1, meso: 1)]
        #expect(try BackupCodec.decode(BackupCodec.encode(edges, exportedAt: Date())).records == edges)
    }

    @Test func duplicateIDsAreRejected() throws {
        let id = UUID()
        let records = [rec(day(2026, 11, 9), 450_000, id: id), rec(day(2026, 11, 15), 320_000, id: id)]
        #expect(throws: BackupError.duplicateID(id)) {
            try BackupCodec.decode(BackupCodec.encode(records, exportedAt: Date()))
        }
    }

    @Test func invalidRecordIsReportedBeforeDuplicate() throws {
        let id = UUID()
        let zeroWon = rec(day(2026, 11, 3), 0)
        let records = [rec(day(2026, 11, 9), 450_000, id: id), rec(day(2026, 11, 15), 320_000, id: id), zeroWon]
        #expect(throws: BackupError.invalidRecord(zeroWon.id)) {
            try BackupCodec.decode(BackupCodec.encode(records, exportedAt: Date()))
        }
    }

    @Test func fileNameUsesTheCalendarsLocalDay() throws {
        let morning = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 10)))
        #expect(BackupCodec.fileName(exportedAt: morning, calendar: seoul) == "mpocket-backup-2026-11-18.json")

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let earlyMorning = try #require(seoul.date(from: DateComponents(year: 2026, month: 11, day: 18, minute: 30)))
        #expect(BackupCodec.fileName(exportedAt: earlyMorning, calendar: seoul) == "mpocket-backup-2026-11-18.json")
        #expect(BackupCodec.fileName(exportedAt: earlyMorning, calendar: utc) == "mpocket-backup-2026-11-17.json")

        let january = try #require(seoul.date(from: DateComponents(year: 2027, month: 1, day: 5, hour: 9)))
        #expect(BackupCodec.fileName(exportedAt: january, calendar: seoul) == "mpocket-backup-2027-01-05.json")
    }
}

private let fixedID = UUID(uuidString: "6F9619FF-8B86-D011-B42D-00C04FC964FF")!

private func rawBackup(version: Int = 1, date: String = "2026-11-15") -> Data {
    Data("""
    {"formatVersion": \(version), "exportedAt": 0, "records": [
        {"id": "\(fixedID.uuidString)", "date": "\(date)", "amountWon": 320000, "mesoEok": 100, "createdAt": 0.5}
    ]}
    """.utf8)
}
