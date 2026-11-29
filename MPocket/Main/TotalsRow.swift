import SwiftUI
import MPocketCore

struct TotalsRow: View {
    let summary: LedgerSummary

    var body: some View {
        HStack(spacing: 8) {
            slot("올해", summary.thisYearWon)
            slot("작년", summary.lastYearWon)
            slot("전체", summary.totalWon)
        }
    }

    private func slot(_ label: String, _ won: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.maple(.bold, size: 11))
                .foregroundStyle(Maple.slotLabel)
            Text(Won.compact(won))
                .font(.maple(.bold, size: 15))
                .foregroundStyle(Maple.text)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .mapleFrame(fill: Maple.windowFill, innerRing: true)
    }
}
