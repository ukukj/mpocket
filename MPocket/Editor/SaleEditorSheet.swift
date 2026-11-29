import SwiftUI
import MPocketCore

struct SaleEditorSheet: View {
    private let target: EditorTarget
    @State private var draft: SaleDraft
    @State private var contentHeight: CGFloat = 360
    /** 닫히는 동안 한 번 더 눌러 같은 기록이 두 번 들어가지 않도록 */
    @State private var isClosing = false
    @State private var saveFailed = false
    @State private var isPickingDate = false
    @State private var focusBeforeDate: Field?
    @FocusState private var focus: Field?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private enum Field {
        case amount
        case meso
    }

    private static let sheetCornerRadius: CGFloat = 18
    private static let topBorderWidth: CGFloat = 2

    init(target: EditorTarget) {
        self.target = target
        switch target {
        case .new:
            _draft = State(initialValue: SaleDraft(date: LocalDate(Date())))
        case .edit(let record):
            _draft = State(initialValue: SaleDraft(record: record))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            dateRow
                .padding(.top, 6)
            amountRow
            if amountIsInvalid {
                message("숫자만, 최대 99억 9,999만 원까지 적어 줘", color: Maple.error)
            }
            mesoRow
            mesoMessage
            buttons
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height
        } action: { height in
            contentHeight = height
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .foregroundStyle(Maple.text)
        .tint(Maple.inputFocus)
        // 키보드가 뜨면 시트가 약 30pt 커지고, 그만큼 높이에서 빼면 키보드가 숨는 순간 시트가 접힘
        .presentationDetents([.height(contentHeight)])
        .presentationCornerRadius(Self.sheetCornerRadius)
        .presentationBackground(Maple.windowFill)
        .interactiveDismissDisabled(hasInput)
        .onChange(of: draft.amountText) { _, text in
            // 바인딩 setter 에서 고치면 결과가 이전 값과 같을 때 칸이 다시 안 그려져 친 글자가 남음
            let formatted = SaleDraft.formatAmountInput(text)
            if formatted != text {
                draft.amountText = formatted
            }
        }
        .alert("저장하지 못했어. 다시 시도해 줘.", isPresented: $saveFailed) {
            Button("확인", role: .cancel) {}
        }
    }

    private var isNew: Bool {
        if case .new = target {
            return true
        }
        return false
    }

    private var hasInput: Bool {
        !draft.amountText.isEmpty || !draft.mesoText.isEmpty
    }

    private var amountIsInvalid: Bool {
        !draft.amountText.isEmpty && draft.amountWon == nil
    }

    private var titleBar: some View {
        HStack {
            OutlinedText(isNew ? "기록 추가" : "기록 수정", size: 15, outline: Maple.titleOutline, outlineWidth: 1)
            Spacer(minLength: 8)
            Button {
                dismiss()
            } label: {
                OutlinedText("✕", size: 15, outline: Maple.titleOutline, outlineWidth: 1)
                    .padding(10)
                    .contentShape(Rectangle())
                    .padding(-10)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("닫기")
        }
        .padding(.horizontal, 14)
        .padding(.top, 2 + 9)
        .padding(.bottom, 7)
        .background {
            let innerRadius = Self.sheetCornerRadius - Self.topBorderWidth
            ZStack {
                Maple.border
                LinearGradient(colors: [Maple.titleTop, Maple.titleBottom], startPoint: .top, endPoint: .bottom)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: innerRadius, topTrailingRadius: innerRadius))
                    .padding(.top, Self.topBorderWidth)
            }
        }
        .overlay(alignment: .bottom) {
            Maple.border.frame(height: 2)
        }
    }

    private var dateRow: some View {
        let dateText = "\(draft.date.isoString) (\(draft.date.weekdayKorean))"
        return row("날짜") {
            // 시스템 날짜 칸은 글꼴·요일 표시를 못 바꿔서 칸 전체를 버튼으로 두고 달력만 띄움
            Button {
                // 키보드가 떠 있으면 시트가 올라가 달력이 들어갈 자리가 모자람
                focusBeforeDate = focus
                focus = nil
                isPickingDate = true
            } label: {
                InputBox(focused: isPickingDate) {
                    Text(verbatim: dateText)
                        .font(.maple(.bold, size: 16))
                    Spacer(minLength: 0)
                    unit("▾")
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("날짜")
            .accessibilityValue(dateText)
            .popover(isPresented: $isPickingDate) {
                DatePicker("날짜", selection: dateBinding, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.graphical)
                    .environment(\.calendar, .deviceGregorian)
                    .environment(\.locale, Locale(identifier: "ko_KR"))
                    .frame(width: 320)
                    .padding(8)
                    .presentationCompactAdaptation(.popover)
            }
            .onChange(of: isPickingDate) { _, picking in
                if !picking {
                    focus = focusBeforeDate
                }
            }
        }
    }

    private var dateBinding: Binding<Date> {
        Binding {
            draft.date.date()
        } set: { date in
            draft.date = LocalDate(date)
        }
    }

    private var amountRow: some View {
        row("받은 금액") {
            InputBox(focused: focus == .amount) {
                TextField("", text: $draft.amountText)
                    .keyboardType(.numberPad)
                    .focused($focus, equals: .amount)
                    .font(.maple(.bold, size: 16))
                    .accessibilityLabel("받은 금액")
                unit("원")
            }
            .onTapGesture {
                focus = .amount
            }
        }
    }

    private var mesoRow: some View {
        row("판 메소") {
            InputBox(focused: focus == .meso) {
                TextField("", text: $draft.mesoText)
                    .keyboardType(.numberPad)
                    .focused($focus, equals: .meso)
                    .font(.maple(.bold, size: 16))
                    .accessibilityLabel("판 메소")
                unit("억")
            }
            .onTapGesture {
                focus = .meso
            }
        }
    }

    @ViewBuilder
    private var mesoMessage: some View {
        if draft.mesoInput == .invalid {
            message("억 단위 숫자로 적어 줘", color: Maple.error)
        } else if let perEok = draft.perEokPreview {
            HStack(spacing: 4) {
                CoinIcon()
                Text("억당 \(Won.grouped(perEok))원")
            }
            .messageStyle(color: Maple.hint)
        } else {
            message(" ", color: Maple.hint)
                .accessibilityHidden(true)
        }
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            if isNew {
                Button("저장하고 하나 더") {
                    save(continuing: true)
                }
                .buttonStyle(MapleButtonStyle(.secondary))
            }
            Button("저장") {
                save(continuing: false)
            }
            .buttonStyle(MapleButtonStyle(.primary))
        }
        .disabled(!draft.canSave || isClosing)
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    private func row<Box: View>(_ label: String, @ViewBuilder box: () -> Box) -> some View {
        HStack(spacing: 0) {
            Text(label)
                .font(.maple(.bold, size: 13))
                .foregroundStyle(Maple.subtext)
                .frame(width: 64, alignment: .leading)
                .accessibilityHidden(true)
            box()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }

    private func unit(_ text: String) -> some View {
        Text(text)
            .font(.maple(.bold, size: 13))
            .foregroundStyle(Maple.subtext)
    }

    private func message(_ text: String, color: Color) -> some View {
        Text(text)
            .messageStyle(color: color)
    }

    private func save(continuing: Bool) {
        let record: SaleRecord?
        switch target {
        case .new:
            record = draft.makeRecord(id: UUID(), createdAt: Date())
        case .edit(let original):
            record = draft.makeRecord(id: original.id, createdAt: original.createdAt)
        }
        guard let record else {
            return
        }
        let store = LedgerStore(context: context)
        do {
            if isNew {
                try store.add(record)
            } else {
                try store.update(record)
            }
        } catch {
            saveFailed = true
            return
        }
        if continuing {
            draft.clearForNext()
            focus = .amount
        } else {
            isClosing = true
            dismiss()
        }
    }
}

private struct InputBox<Content: View>: View {
    let focused: Bool
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8)
        HStack(spacing: 6) {
            content
        }
        .padding(.horizontal, 10)
        .frame(height: 39)
        .frame(maxWidth: .infinity)
        .background(shape.fill(.white))
        .overlay(shape.strokeBorder(focused ? Maple.inputFocus : Maple.inputBorder, lineWidth: focused ? 2 : 1.5))
        .background {
            RoundedRectangle(cornerRadius: 11)
                .fill(Maple.inputFocus.opacity(focused ? 0.18 : 0))
                .padding(-3)
        }
        .contentShape(Rectangle())
    }
}

private extension View {
    func messageStyle(color: Color) -> some View {
        font(.maple(.light, size: 12))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, minHeight: 15, alignment: .leading)
            .padding(.leading, 14 + 64)
            .padding(.trailing, 14)
            .padding(.top, -2)
    }
}
