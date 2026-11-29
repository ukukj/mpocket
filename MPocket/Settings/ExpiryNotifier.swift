import Foundation
import UserNotifications
import MPocketCore

@MainActor
enum ExpiryNotifier {
    enum Outcome {
        case skipped
        case scheduled
        case notAllowed
    }

    nonisolated static let enabledKey = "expiryReminderEnabled"
    nonisolated static let enabledDefault = true
    private static let identifier = "expiry-reminder"
    /** 권한 창을 기다리는 사이 토글이 꺼지면 그 뒤에 예약하지 않도록 마지막 요청 값을 둠 */
    private static var latestEnabled = false
    private static let cachedExpiration = loadExpiration()

    static func expirationDate() -> Date? {
        cachedExpiration
    }

    @discardableResult
    static func reschedule(enabled: Bool) async -> Outcome {
        latestEnabled = enabled
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard enabled,
              let expiration = expirationDate(),
              InstallExpiry.reminderDate(expiration: expiration, now: Date()) != nil
        else {
            return .skipped
        }
        let granted: Bool
        do {
            granted = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            granted = false
        }
        guard latestEnabled else {
            return .skipped
        }
        guard granted else {
            return .notAllowed
        }
        // 권한 창에 머문 사이 알림 시각이 지났을 수 있어 다시 구함
        guard let fireDate = InstallExpiry.reminderDate(expiration: expiration, now: Date()) else {
            return .skipped
        }
        let content = UNMutableNotificationContent()
        content.title = "메포켓 설치가 내일 만료돼"
        content.body = "맥에서 Xcode로 다시 설치해 줘. 기록은 그대로 남아."
        content.sound = .default
        // 간격이 0 이하면 트리거 생성에서 예외로 죽음
        let trigger = UNTimeIntervalNotificationTrigger(
            timeInterval: max(fireDate.timeIntervalSinceNow, 1), repeats: false
        )
        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        } catch {
            return .notAllowed
        }
        return .scheduled
    }

    private static func loadExpiration() -> Date? {
        #if DEBUG && targetEnvironment(simulator)
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-fakeExpiresIn"),
           arguments.indices.contains(index + 1),
           let seconds = TimeInterval(arguments[index + 1]) {
            return Date().addingTimeInterval(seconds)
        }
        #endif
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url)
        else {
            return nil
        }
        return InstallExpiry.expirationDate(fromProvisioningProfile: data)
    }
}
