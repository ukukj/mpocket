import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import MPocketCore

struct SettingsView: View {
    @Query(sort: [SortDescriptor(\Sale.year), SortDescriptor(\Sale.month), SortDescriptor(\Sale.day)])
    private var sales: [Sale]
    @AppStorage("lastBackupAt") private var lastBackupAt: Double = 0
    @AppStorage(ExpiryNotifier.enabledKey) private var reminderEnabled = ExpiryNotifier.enabledDefault
    @State private var now = Date()
    @State private var reminderNotAllowed = false
    @State private var shareURL: URL?
    @State private var showImporter = false
    @State private var pendingBackup: [SaleRecord]?
    @State private var alert: SettingsAlert?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            SkyBackground()
            ScrollView {
                VStack(spacing: 12) {
                    header
                    backupWindow
                    installWindow
                    recordsWindow
                    Text("글꼴: 메이플스토리 서체 © NEXON Korea")
                        .font(.maple(.light, size: 11))
                        .foregroundStyle(Maple.subtext)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 16)
            }
            if let pendingBackup {
                RestoreConfirmView(preview: RestorePreview(current: sales.map(\.record), backup: pendingBackup)) {
                    self.pendingBackup = nil
                } onRestore: {
                    restore(pendingBackup)
                }
            }
        }
        .foregroundStyle(Maple.text)
        .toolbar(.hidden, for: .navigationBar)
        .background {
            ShareSheet(url: $shareURL) { completed in
                if completed {
                    now = Date()
                    lastBackupAt = now.timeIntervalSince1970
                }
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
            Task {
                await readBackup(result)
            }
        }
        .alert(alert?.title ?? "", isPresented: alertShown, presenting: alert) { _ in
            Button("확인", role: .cancel) {}
        } message: { alert in
            if let message = alert.message {
                Text(message)
            }
        }
        .task {
            await refreshReminder()
        }
        .onChange(of: reminderEnabled) {
            Task {
                await refreshReminder()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                now = Date()
                Task {
                    await refreshReminder()
                }
            }
        }
    }

    private var alertShown: Binding<Bool> {
        Binding {
            alert != nil
        } set: { shown in
            if !shown {
                alert = nil
            }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Text("‹")
                    .font(.maple(.bold, size: 20))
                    .foregroundStyle(Maple.appTitleOutline)
                    .frame(width: 30, height: 30)
                    .mapleFrame(fill: Maple.windowFill, depth: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("뒤로")
            OutlinedText("설정", size: 24, outline: Maple.appTitleOutline, drop: 4)
            Spacer()
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    private var backupWindow: some View {
        MapleWindow(title: "백업") {
            VStack(alignment: .leading, spacing: 0) {
                keyValue("마지막 백업", lastBackupText)
                VStack(spacing: 10) {
                    Button("📤 백업 내보내기", action: exportBackup)
                        .buttonStyle(MapleButtonStyle(.primary))
                    Button("📥 백업에서 복원") {
                        showImporter = true
                    }
                    .buttonStyle(MapleButtonStyle(.secondary))
                }
                note("앱을 지우면 기록도 같이 지워져. 백업 파일은 파일 앱이나 에어드롭으로 폰 밖에 옮겨 둬.")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private var lastBackupText: String {
        guard lastBackupAt > 0 else {
            return "아직 없음"
        }
        return LastBackup.text(backedUpAt: Date(timeIntervalSince1970: lastBackupAt), now: now)
    }

    private func exportBackup() {
        do {
            let exportedAt = Date()
            let data = try BackupCodec.encode(LedgerStore(context: context).allRecords(), exportedAt: exportedAt)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(BackupCodec.fileName(exportedAt: exportedAt))
            try data.write(to: url, options: .atomic)
            shareURL = url
        } catch {
            alert = SettingsAlert(title: "백업 파일을 만들지 못했어. 다시 시도해 줘.", message: nil)
        }
    }

    private func readBackup(_ result: Result<URL, Error>) async {
        let data: Data
        do {
            data = try await BackupFileReader.read(result.get())
        } catch {
            alert = SettingsAlert(title: "백업 파일을 읽을 수 없어", message: "파일을 열지 못했어. 다시 시도해 줘.")
            return
        }
        do {
            pendingBackup = try BackupCodec.decode(data).records
        } catch {
            alert = SettingsAlert(title: "백업 파일을 읽을 수 없어", message: Self.reason(for: error))
        }
    }

    private static func reason(for error: Error) -> String {
        switch error as? BackupError {
        case .unsupportedVersion:
            return "지원하지 않는 백업 버전이야."
        case .invalidRecord, .duplicateID:
            return "백업 내용이 손상됐어."
        case .unreadable, nil:
            return "메포켓 백업 파일 형식이 아니야."
        }
    }

    private func restore(_ records: [SaleRecord]) {
        pendingBackup = nil
        do {
            try LedgerStore(context: context).replaceAll(with: records)
        } catch {
            alert = SettingsAlert(title: "복원하지 못했어. 기록은 그대로야.", message: nil)
        }
    }

    private var installWindow: some View {
        let status = expiryStatus
        return MapleWindow(title: "앱 설치") {
            VStack(alignment: .leading, spacing: 0) {
                keyValue("설치 만료", status.text)
                if let gauge = status.gauge {
                    ExpiryGauge(fraction: gauge.fraction, label: gauge.label)
                        .padding(.top, 2)
                        .padding(.bottom, 4)
                }
                Toggle("만료 하루 전 알림", isOn: $reminderEnabled)
                    .toggleStyle(MapleToggleStyle())
                    .font(.maple(.light, size: 13.5))
                    .padding(.top, 10)
                if reminderEnabled && reminderNotAllowed {
                    Text("설정 앱에서 알림을 허용해 줘")
                        .font(.maple(.light, size: 12))
                        .foregroundStyle(Maple.error)
                        .padding(.top, 6)
                }
                note("만료돼도 기록은 남아. 맥에서 Xcode로 다시 설치하면 돼.")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private var expiryStatus: (text: String, gauge: (fraction: Double, label: String)?) {
        guard let expiration = ExpiryNotifier.expirationDate() else {
            return ("확인 불가 (시뮬레이터)", nil)
        }
        let days = InstallExpiry.daysLeft(until: expiration, now: now)
        let fraction = min(max(Double(days) / 7, 0), 1)
        if expiration <= now {
            return ("만료됨", (fraction, "만료됨"))
        }
        if days == 0 {
            return ("오늘 만료", (fraction, "오늘 만료"))
        }
        let date = LocalDate(expiration)
        return ("\(date.month)월 \(date.day)일 (\(days)일 남음)", (fraction, "\(days)일 남음"))
    }

    private func refreshReminder() async {
        reminderNotAllowed = await ExpiryNotifier.reschedule(enabled: reminderEnabled) == .notAllowed
    }

    private var recordsWindow: some View {
        MapleWindow(title: "기록") {
            VStack(spacing: 0) {
                keyValue("전체", "\(sales.count)건")
                keyValue("첫 기록", sales.first?.record.date.isoString ?? "-", bottom: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }

    private func keyValue(_ key: String, _ value: String, bottom: CGFloat = 8) -> some View {
        HStack {
            Text(key)
                .foregroundStyle(Maple.subtext)
            Spacer(minLength: 8)
            Text(value)
        }
        .font(.maple(.light, size: 13.5))
        .padding(.top, 2)
        .padding(.bottom, bottom)
        .accessibilityElement(children: .combine)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.maple(.light, size: 12))
            .foregroundStyle(Maple.subtext)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 8)
    }
}

private struct SettingsAlert {
    let title: String
    let message: String?
}

private enum BackupFileReader {
    static func read(_ url: URL) async throws -> Data {
        try await Task.detached(priority: .userInitiated) {
            try coordinatedRead(url)
        }.value
    }

    /** iCloud 에만 있는 파일도 내려받아 읽도록 파일 조정자를 거침 */
    private static func coordinatedRead(_ url: URL) throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped {
                url.stopAccessingSecurityScopedResource()
            }
        }
        var coordinatorError: NSError?
        var result: Result<Data, Error> = .failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinatorError) { readURL in
            result = Result {
                try Data(contentsOf: readURL)
            }
        }
        if let coordinatorError {
            throw coordinatorError
        }
        return try result.get()
    }
}

private struct ExpiryGauge: View {
    let fraction: Double
    let label: String

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                LinearGradient(
                    stops: [
                        .init(color: Maple.gaugeTop, location: 0),
                        .init(color: Maple.gaugeMiddle, location: 0.5),
                        .init(color: Maple.gaugeBottom, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(width: proxy.size.width * fraction)
            }
            OutlinedText(label, size: 10, outline: Maple.gaugeTextOutline, outlineWidth: 1)
        }
        .frame(height: 14)
        .background(Maple.gaugeTrack)
        .clipShape(Capsule())
        .padding(2)
        .background(Capsule().fill(Maple.gaugeBorder))
        .accessibilityElement(children: .combine)
    }
}

private struct MapleToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer(minLength: 8)
            let isOn = configuration.isOn
            Capsule()
                .fill(isOn ? Maple.primaryBottom : Maple.inputBorder)
                .overlay(Capsule().strokeBorder(isOn ? Maple.primaryBorder : Maple.border, lineWidth: 2))
                .frame(width: 46, height: 28)
                .overlay(alignment: isOn ? .trailing : .leading) {
                    Circle()
                        .fill(.white)
                        .shadow(color: .black.opacity(0.3), radius: 1, y: 1)
                        .frame(width: 20, height: 20)
                        .padding(4)
                }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            withAnimation(.easeOut(duration: 0.15)) {
                configuration.isOn.toggle()
            }
        }
    }
}
