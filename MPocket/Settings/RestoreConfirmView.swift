import SwiftUI
import MPocketCore

struct RestoreConfirmView: View {
    let preview: RestorePreview
    let onCancel: () -> Void
    let onRestore: () -> Void

    var body: some View {
        ZStack {
            Maple.dim
                .ignoresSafeArea()
                .accessibilityHidden(true)
            MapleWindow(title: "백업에서 복원", titleBar: .dialog) {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        countBox(preview.currentCount, label: "지금 기록", lastDate: preview.currentLastDate)
                        Text("→")
                            .font(.maple(.bold, size: 18))
                            .foregroundStyle(Maple.hint)
                            .accessibilityHidden(true)
                        countBox(preview.backupCount, label: "백업 파일", lastDate: preview.backupLastDate)
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 10)
                    warning
                    HStack(spacing: 10) {
                        Button("취소", action: onCancel)
                            .buttonStyle(MapleButtonStyle(.secondary))
                        Button("복원", action: onRestore)
                            .buttonStyle(MapleButtonStyle(.danger))
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
            .padding(.horizontal, 26)
            .accessibilityAddTraits(.isModal)
        }
    }

    private var warningText: String {
        let replaced = "지금 기록은 전부 지워지고 백업 내용으로 바뀌어."
        guard preview.removedCount > 0 else {
            return replaced
        }
        return "\(replaced) 백업에 없는 \(preview.removedCount)건은 사라져."
    }

    private var warning: some View {
        HStack(alignment: .top, spacing: 6) {
            Text("!")
                .font(.maple(.bold, size: 11))
                .foregroundStyle(.white)
                .frame(width: 16, height: 16)
                .background(Circle().fill(Maple.dangerBottom))
                .overlay(Circle().strokeBorder(Maple.dangerBorder, lineWidth: 1.2))
                .padding(.top, 1)
                .accessibilityHidden(true)
            Text(warningText)
                .font(.maple(.light, size: 12.5))
                .foregroundStyle(Maple.error)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func countBox(_ count: Int, label: String, lastDate: LocalDate?) -> some View {
        let last = lastDate?.shortText(currentYear: LocalDate(Date()).year) ?? "-"
        let shape = RoundedRectangle(cornerRadius: 8)
        return VStack(spacing: 2) {
            Text("\(count)건")
                .font(.maple(.bold, size: 20))
                .foregroundStyle(Maple.text)
            Text("\(label)\n마지막 \(last)")
                .font(.maple(.light, size: 11))
                .foregroundStyle(Maple.subtext)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(shape.fill(.white))
        .overlay(shape.strokeBorder(Maple.inputBorder, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }
}
