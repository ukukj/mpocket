import SwiftUI
import SwiftData
import MPocketCore

enum EditorTarget: Identifiable {
    case new
    case edit(SaleRecord)

    var id: String {
        switch self {
        case .new:
            return "new"
        case .edit(let record):
            return record.id.uuidString
        }
    }
}

struct MainView: View {
    @Query(sort: [SortDescriptor(\Sale.year), SortDescriptor(\Sale.month), SortDescriptor(\Sale.day)])
    private var sales: [Sale]
    @State private var editorTarget: EditorTarget?
    @State private var showSettings = false
    @State private var deleteFailed = false
    @State private var quickActions = QuickActionCenter.shared
    @State private var today = LocalDate(Date())
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var context
    #if DEBUG && targetEnvironment(simulator)
    @State private var appliedLaunchArguments = false
    #endif

    private enum AddButton {
        static let size: CGFloat = 53
        static let borderWidth: CGFloat = 2.5
        static let depth: CGFloat = 4
        static let trailingPadding: CGFloat = 18
        static let bottomPadding: CGFloat = 8
        static let gapAboveLastRow: CGFloat = 14
        static let scrollClearance = size + borderWidth * 2 + depth + bottomPadding + gapAboveLastRow
    }

    var body: some View {
        let records = sales.map(\.record)
        let summary = LedgerSummary(records: records, today: today)
        let sections = MonthSection.group(records)

        ZStack(alignment: .bottomTrailing) {
            SkyBackground()
            ScrollView {
                VStack(spacing: 10) {
                    header
                    SummaryWindow(summary: summary)
                    MonthlyBarsWindow(summary: summary)
                    TotalsRow(summary: summary)
                    if sections.isEmpty {
                        emptyWindow
                    } else {
                        ForEach(sections) { section in
                            MonthSectionWindow(section: section, currentYear: today.year) { record in
                                editorTarget = .edit(record)
                            } onDelete: { record in
                                delete(record)
                            }
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, AddButton.scrollClearance)
            }
            addButton
                .padding(.trailing, AddButton.trailingPadding)
                .padding(.bottom, AddButton.bottomPadding)
        }
        .foregroundStyle(Maple.text)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showSettings) {
            SettingsView()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                today = LocalDate(Date())
            }
        }
        .sheet(item: $editorTarget) { target in
            SaleEditorSheet(target: target)
        }
        // 첫 실행 바로가기는 이 뷰가 뜨기 전에 값이 서 있을 수 있어 initial 로도 봄
        .onChange(of: quickActions.addRequested, initial: true) { _, requested in
            if requested {
                if editorTarget == nil {
                    editorTarget = .new
                }
                quickActions.addRequested = false
            }
        }
        .alert("지우지 못했어. 다시 시도해 줘.", isPresented: $deleteFailed) {
            Button("확인", role: .cancel) {}
        }
        #if DEBUG && targetEnvironment(simulator)
        .onAppear {
            guard !appliedLaunchArguments else {
                return
            }
            appliedLaunchArguments = true
            if ProcessInfo.processInfo.arguments.contains("-openEditor") {
                editorTarget = .new
            }
            if ProcessInfo.processInfo.arguments.contains("-openSettings") {
                showSettings = true
            }
        }
        #endif
    }

    private func delete(_ record: SaleRecord) {
        do {
            try LedgerStore(context: context).delete(id: record.id)
        } catch {
            deleteFailed = true
        }
    }

    private var header: some View {
        HStack {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("🍁")
                    .font(.system(size: 26))
                OutlinedText("메포켓", size: 26, outline: Maple.appTitleOutline, drop: 4)
            }
            Spacer()
            Button {
                showSettings = true
            } label: {
                Text("⚙︎")
                    .font(.system(size: 17))
                    .foregroundStyle(Maple.text)
                    .frame(width: 30, height: 30)
                    .mapleFrame(fill: Maple.windowFill, depth: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("설정")
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
        .padding(.bottom, 4)
    }

    private var emptyWindow: some View {
        MapleWindow(title: "시작하기") {
            Text("아직 기록이 없어. + 를 눌러 첫 기록을 남겨 봐.")
                .font(.maple(.light, size: 14))
                .lineSpacing(4)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
        }
    }

    private var addButton: some View {
        Button {
            editorTarget = .new
        } label: {
            OutlinedText("+", size: 34, outline: Maple.primaryBorder)
                .frame(width: AddButton.size, height: AddButton.size)
                .mapleFrame(
                    fill: LinearGradient(
                        colors: [Maple.primaryTop, Maple.primaryBottom], startPoint: .top, endPoint: .bottom
                    ),
                    border: Maple.primaryBorder,
                    borderWidth: AddButton.borderWidth,
                    depth: AddButton.depth,
                    cornerRadius: 29
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("기록 추가")
    }
}
