import SwiftUI
import MPocketCore

struct MonthlyBarsWindow: View {
    let summary: LedgerSummary

    private static let chartHeight: CGFloat = 78
    private static let bubbleSpace: CGFloat = 26
    private static let bubbleGap: CGFloat = 3

    var body: some View {
        let fractions = BarScale.fractions(summary.monthlyWon)
        MapleWindow(title: "\(summary.today.year) 월별 수익", trailing: bestText) {
            VStack(spacing: 4) {
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(0..<12, id: \.self) { index in
                        bar(fraction: fractions[index], isNow: index + 1 == summary.today.month)
                    }
                }
                .frame(height: Self.bubbleSpace + Self.chartHeight, alignment: .bottom)
                .padding(.bottom, 2)
                .overlay(alignment: .bottom) {
                    Maple.chartBaseline.frame(height: 2)
                }
                HStack(spacing: 4) {
                    ForEach(1...12, id: \.self) { month in
                        Text(String(month))
                            .font(.maple(.light, size: 10))
                            .foregroundStyle(Maple.subtext)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 6)
        }
    }

    private var bestText: String? {
        summary.bestMonth.map { "최고 \($0)월 \(Won.compact(summary.monthlyWon[$0 - 1]))" }
    }

    private func bar(fraction: Double, isNow: Bool) -> some View {
        BarShape(fill: isNow ? Maple.barNow : Maple.bar, border: isNow ? Maple.barNowBorder : Maple.barBorder)
            .opacity(fraction > 0 ? 1 : 0)
            .frame(height: Self.chartHeight * fraction)
            .overlay(alignment: .top) {
                if isNow {
                    Bubble(text: Won.compact(summary.thisMonthWon))
                        .fixedSize()
                        .alignmentGuide(.top) { $0[.bottom] + Self.bubbleGap }
                }
            }
            .frame(maxWidth: .infinity)
            .zIndex(isNow ? 1 : 0)
    }
}

private struct BarShape: View {
    let fill: Color
    let border: Color

    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4)
            .fill(border)
            .overlay {
                UnevenRoundedRectangle(topLeadingRadius: 2.5, topTrailingRadius: 2.5)
                    .fill(fill)
                    .padding([.top, .horizontal], 1.5)
            }
    }
}

private struct Bubble: View {
    let text: String

    var body: some View {
        VStack(spacing: 0) {
            Text(text)
                .font(.maple(.bold, size: 11))
                .foregroundStyle(Maple.text)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 8).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Maple.border, lineWidth: 1.5))
            Tail()
                .fill(Maple.border)
                .frame(width: 8, height: 4)
        }
    }
}

private struct Tail: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
