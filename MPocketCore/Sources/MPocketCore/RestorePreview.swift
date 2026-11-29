import Foundation

public struct RestorePreview: Equatable, Sendable {
    public let currentCount: Int
    public let backupCount: Int
    public let removedCount: Int
    public let currentLastDate: LocalDate?
    public let backupLastDate: LocalDate?

    public init(current: [SaleRecord], backup: [SaleRecord]) {
        let backupIDs = Set(backup.map(\.id))
        currentCount = current.count
        backupCount = backup.count
        removedCount = current.filter { !backupIDs.contains($0.id) }.count
        currentLastDate = current.map(\.date).max()
        backupLastDate = backup.map(\.date).max()
    }
}
