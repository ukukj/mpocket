import Foundation

public struct BackupFile: Codable, Equatable, Sendable {
    public let formatVersion: Int
    public let exportedAt: Date
    public let records: [SaleRecord]
}

public enum BackupError: Error, Equatable {
    case unreadable
    case unsupportedVersion(Int)
    case invalidRecord(UUID)
    case duplicateID(UUID)
}

public enum BackupCodec {
    public static let currentVersion = 1

    public static func encode(_ records: [SaleRecord], exportedAt: Date) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .deferredToDate
        return try encoder.encode(BackupFile(formatVersion: currentVersion, exportedAt: exportedAt, records: records))
    }

    public static func decode(_ data: Data) throws -> BackupFile {
        let version = try decodeOrUnreadable(VersionHeader.self, from: data).formatVersion
        guard version == currentVersion else {
            throw BackupError.unsupportedVersion(version)
        }
        let file = try decodeOrUnreadable(BackupFile.self, from: data)
        if let invalid = file.records.first(where: { !isValid($0) }) {
            throw BackupError.invalidRecord(invalid.id)
        }
        var seen = Set<UUID>()
        for record in file.records {
            guard seen.insert(record.id).inserted else {
                throw BackupError.duplicateID(record.id)
            }
        }
        return file
    }

    public static func fileName(exportedAt: Date, calendar: Calendar = .deviceGregorian) -> String {
        "mpocket-backup-\(LocalDate(exportedAt, calendar: calendar).isoString).json"
    }

    private struct VersionHeader: Decodable {
        let formatVersion: Int
    }

    private static func decodeOrUnreadable<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .deferredToDate
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw BackupError.unreadable
        }
    }

    private static func isValid(_ record: SaleRecord) -> Bool {
        guard (1...Won.maxAmount).contains(record.amountWon) else {
            return false
        }
        return record.mesoEok.map { (1...Meso.maxEok).contains($0) } ?? true
    }
}
