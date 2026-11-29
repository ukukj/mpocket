import SwiftUI
import MPocketCore

struct SummaryWindow: View {
    let summary: LedgerSummary

    var body: some View {
        MapleWindow(title: "\(summary.today.month)월 수익", trailing: "\(summary.thisMonthCount)건") {
            VStack(alignment: .leading, spacing: 6) {
                OutlinedText(
                    Won.full(summary.thisMonthWon), size: 36, fill: Maple.damage, outline: Maple.damageOutline,
                    outlineWidth: 1.2, drop: 3
                )
                if summary.thisMonthMesoEok > 0 {
                    HStack(spacing: 5) {
                        CoinIcon()
                        Text(mesoLine)
                            .font(.maple(.light, size: 12.5))
                            .foregroundStyle(Maple.subtext)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 10)
        }
    }

    private var mesoLine: String {
        let meso = "판 메소 \(Meso.eokText(summary.thisMonthMesoEok))"
        guard let average = summary.thisMonthAveragePerEokWon else {
            return meso
        }
        return "\(meso) · 억당 평균 \(Won.grouped(average))원"
    }
}
