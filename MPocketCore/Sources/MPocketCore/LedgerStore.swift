import Foundation
import SwiftData

public enum LedgerStoreError: Error, Equatable {
    case notFound(UUID)
}

@MainActor
public final class LedgerStore {
    private let context: ModelContext

    public init(context: ModelContext) {
        self.context = context
    }

    public func allRecords() throws -> [SaleRecord] {
        let descriptor = FetchDescriptor<Sale>(sortBy: [
            SortDescriptor(\.year), SortDescriptor(\.month), SortDescriptor(\.day), SortDescriptor(\.createdAt)
        ])
        return try context.fetch(descriptor).map(\.record)
    }

    public func add(_ record: SaleRecord) throws {
        context.insert(Sale(record: record))
        try saveOrRollback()
    }

    public func update(_ record: SaleRecord) throws {
        let sale = try existingSale(id: record.id)
        sale.year = record.date.year
        sale.month = record.date.month
        sale.day = record.date.day
        sale.amountWon = record.amountWon
        sale.mesoEok = record.mesoEok
        try saveOrRollback()
    }

    public func delete(id: UUID) throws {
        context.delete(try existingSale(id: id))
        try saveOrRollback()
    }

    public func replaceAll(with records: [SaleRecord]) throws {
        // delete(model:) 는 save 전에 저장소에서 바로 지워 rollback 으로 못 되돌리므로 한 건씩 지움
        for sale in try context.fetch(FetchDescriptor<Sale>()) {
            context.delete(sale)
        }
        for record in records {
            context.insert(Sale(record: record))
        }
        try saveOrRollback()
    }

    private func saveOrRollback() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            flushChangesLeftAfterRollback()
            throw error
        }
    }

    private func flushChangesLeftAfterRollback() {
        for _ in 0..<2 {
            _ = try? context.fetch(FetchDescriptor<Sale>())
        }
    }

    private func existingSale(id: UUID) throws -> Sale {
        var descriptor = FetchDescriptor<Sale>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let sale = try context.fetch(descriptor).first else {
            throw LedgerStoreError.notFound(id)
        }
        return sale
    }
}
