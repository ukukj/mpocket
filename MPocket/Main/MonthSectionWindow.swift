import SwiftUI
import MPocketCore

struct MonthSectionWindow: View {
    let section: MonthSection
    let currentYear: Int
    let onEdit: (SaleRecord) -> Void
    let onDelete: (SaleRecord) -> Void

    var body: some View {
        MapleWindow(title: section.title(currentYear: currentYear), trailing: Won.full(section.totalWon)) {
            VStack(spacing: 0) {
                ForEach(Array(section.records.enumerated()), id: \.element.id) { index, record in
                    if index > 0 {
                        DashedDivider()
                    }
                    SwipeToDeleteRow {
                        onEdit(record)
                    } onConfirmedDelete: {
                        onDelete(record)
                    } content: {
                        row(record)
                    }
                }
            }
        }
    }

    private func row(_ record: SaleRecord) -> some View {
        HStack(spacing: 10) {
            Text(verbatim: "\(record.date.month)/\(record.date.day)")
                .font(.maple(.light, size: 12))
                .foregroundStyle(Maple.subtext)
                .frame(width: 34, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(Won.full(record.amountWon))
                    .font(.maple(.bold, size: 16))
                    .foregroundStyle(Maple.text)
                detail(record)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func detail(_ record: SaleRecord) -> some View {
        if let eok = record.mesoEok, let perEok = record.perEokWon {
            HStack(spacing: 4) {
                CoinIcon()
                Text("\(Meso.eokText(eok)) · 억당 \(Won.grouped(perEok))원")
                    .font(.maple(.light, size: 12))
                    .foregroundStyle(Maple.subtext)
            }
        } else {
            HStack(spacing: 4) {
                Text("!")
                    .font(.maple(.bold, size: 11))
                    .foregroundStyle(.white)
                    .frame(width: 15, height: 15)
                    .background(Circle().fill(Maple.quest))
                    .overlay(Circle().strokeBorder(Maple.questBorder, lineWidth: 1.2))
                Text("메소 미입력")
                    .font(.maple(.light, size: 11.5))
                    .foregroundStyle(Maple.questText)
            }
        }
    }
}

private struct DashedDivider: View {
    var body: some View {
        Line()
            .stroke(Maple.divider, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            .frame(height: 1.5)
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
