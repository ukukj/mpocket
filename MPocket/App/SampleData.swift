#if DEBUG && targetEnvironment(simulator)
import SwiftUI
import SwiftData
import MPocketCore

enum SampleData {
    static func records(today: LocalDate) -> [SaleRecord] {
        let previous = today.month == 1
            ? (year: today.year - 1, month: 12)
            : (year: today.year, month: today.month - 1)
        var entries: [(date: LocalDate, won: Int, meso: Int?)] = [
            (LocalDate(year: today.year - 1, month: 12, day: 20)!, 500_000, nil),
            (LocalDate(year: previous.year, month: previous.month, day: 28)!, 600_000, 200),
            (LocalDate(year: previous.year, month: previous.month, day: 21)!, 380_000, 120),
            (LocalDate(year: today.year, month: today.month, day: 3)!, 470_000, nil),
            (LocalDate(year: today.year, month: today.month, day: 9)!, 450_000, 150),
            (LocalDate(year: today.year, month: today.month, day: 15)!, 320_000, 100)
        ]
        let fillWon = [900_000, 1_100_000, 1_400_000, 1_200_000, 1_600_000, 1_300_000, 1_500_000, 1_700_000, 750_000,
                       1_000_000]
        for month in stride(from: 1, to: today.month - 1, by: 1) {
            let won = fillWon[month - 1]
            entries.append((LocalDate(year: today.year, month: month, day: 7)!, won - 300_000, (won - 300_000) / 3_100))
            entries.append((LocalDate(year: today.year, month: month, day: 22)!, 300_000, nil))
        }
        return entries.enumerated().map { index, entry in
            SaleRecord(
                id: UUID(), date: entry.date, amountWon: entry.won, mesoEok: entry.meso,
                createdAt: Date(timeIntervalSince1970: TimeInterval(index))
            )
        }
    }
}

extension View {
    func seedSampleDataIfRequested() -> some View {
        modifier(SampleDataSeeder())
    }
}

private struct SampleDataSeeder: ViewModifier {
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.onAppear {
            guard ProcessInfo.processInfo.arguments.contains("-seedSampleData") else {
                return
            }
            do {
                try LedgerStore(context: context).replaceAll(with: SampleData.records(today: LocalDate(Date())))
            } catch {
                fatalError("샘플 데이터 저장 실패: \(error)")
            }
        }
    }
}
#endif
