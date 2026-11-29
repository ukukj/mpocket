import SwiftUI
import SwiftData
import MPocketCore

@main
struct MPocketApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @AppStorage(ExpiryNotifier.enabledKey) private var reminderEnabled = ExpiryNotifier.enabledDefault
    @Environment(\.scenePhase) private var scenePhase

    /** 글꼴 등록이 빠져도 화면은 시스템 글꼴로 조용히 뜨므로 디버그 실행에서 바로 멈춤 */
    init() {
        for weight in MapleWeight.allCases {
            assert(UIFont(name: weight.postScriptName, size: 12) != nil, "글꼴 등록 안 됨: \(weight.postScriptName)")
        }
        let shortcutItems = Bundle.main.object(forInfoDictionaryKey: "UIApplicationShortcutItems") as? [[String: Any]]
        let shortcutTypes = shortcutItems?.compactMap { $0["UIApplicationShortcutItemType"] as? String } ?? []
        assert(
            shortcutTypes.contains(QuickActionCenter.addItemType),
            "Info.plist 바로가기 타입에 \(QuickActionCenter.addItemType) 없음: \(shortcutTypes)"
        )
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                MainView()
            }
            #if DEBUG && targetEnvironment(simulator)
            .seedSampleDataIfRequested()
            #endif
        }
        .modelContainer(for: Sale.self)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await ExpiryNotifier.reschedule(enabled: reminderEnabled)
                }
            }
        }
    }
}
