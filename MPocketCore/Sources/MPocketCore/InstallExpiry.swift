import Foundation

public enum InstallExpiry {
    /// iOS 엔 CMSDecoder 가 없어 서명 덮개 안의 XML 만 바이트로 잘라 읽음
    public static func expirationDate(fromProvisioningProfile data: Data) -> Date? {
        guard let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.upperBound..<data.endIndex),
              let plist = try? PropertyListSerialization.propertyList(
                  from: data.subdata(in: start.lowerBound..<end.upperBound), format: nil
              ),
              let dict = plist as? [String: Any]
        else {
            return nil
        }
        return dict["ExpirationDate"] as? Date
    }

    public static func daysLeft(until expiration: Date, now: Date, calendar: Calendar = .deviceGregorian) -> Int {
        max(calendar.calendarDays(from: now, to: expiration), 0)
    }

    public static func reminderDate(expiration: Date, now: Date) -> Date? {
        let reminder = expiration.addingTimeInterval(-86_400)
        return reminder > now ? reminder : nil
    }
}
