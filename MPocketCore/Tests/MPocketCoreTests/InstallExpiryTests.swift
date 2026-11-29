import Foundation
import Testing
import MPocketCore

struct InstallExpiryTests {
    @Test func parsesEmbeddedPlist() throws {
        let data = profile("<key>ExpirationDate</key><date>2026-11-24T06:34:00Z</date>")
        #expect(parse(data) == (try iso("2026-11-24T06:34:00Z")))
    }

    @Test func garbageIsNil() {
        #expect(parse(Data([0x30, 0x82, 0xFF, 0x00, 0x13])) == nil)
        #expect(parse(Data()) == nil)
        #expect(parse(profile("<key>Name</key><string>x</string>")) == nil)
        #expect(parse(profile("<key>ExpirationDate</key><string>2026-11-24T06:34:00Z</string>")) == nil)
        #expect(parse(Data("<?xml version=\"1.0\"?><plist>".utf8)) == nil)
        #expect(parse(Data("</plist> ~ <?xml".utf8)) == nil)
        #expect(parse(Data("<?xml <<broken</plist>".utf8)) == nil)
    }

    @Test func daysLeft() throws {
        let expiration = try iso("2026-11-24T15:34:00+09:00")
        let left = { (now: String) in InstallExpiry.daysLeft(until: expiration, now: try iso(now), calendar: seoul) }
        #expect(try left("2026-11-18T09:00:00+09:00") == 6)
        #expect(try left("2026-11-18T23:00:00+09:00") == 6)
        #expect(try left("2026-11-25T09:00:00+09:00") == 0)
        #expect(try left("2026-11-24T09:00:00+09:00") == 0)
        #expect(InstallExpiry.daysLeft(until: expiration, now: expiration) == 0)
    }

    @Test func daysLeftFollowsCalendar() throws {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let expiration = try iso("2026-11-24T15:34:00+09:00")
        let earlyMorning = try iso("2026-11-18T00:30:00+09:00")
        #expect(InstallExpiry.daysLeft(until: expiration, now: earlyMorning, calendar: seoul) == 6)
        #expect(InstallExpiry.daysLeft(until: expiration, now: earlyMorning, calendar: utc) == 7)
    }

    @Test func reminder() throws {
        let expiration = try iso("2026-11-24T06:34:00Z")
        let dayBefore = try iso("2026-11-23T06:34:00Z")
        let remind = { (now: Date) in InstallExpiry.reminderDate(expiration: expiration, now: now) }
        #expect(remind(try iso("2026-11-18T00:00:00Z")) == dayBefore)
        #expect(remind(dayBefore.addingTimeInterval(-1)) == dayBefore)
        #expect(remind(dayBefore) == nil)
        #expect(remind(try iso("2026-11-24T05:34:00Z")) == nil)
        #expect(remind(try iso("2026-11-25T00:00:00Z")) == nil)
    }
}

private func parse(_ data: Data) -> Date? {
    InstallExpiry.expirationDate(fromProvisioningProfile: data)
}

private func iso(_ text: String) throws -> Date {
    try #require(ISO8601DateFormatter().date(from: text))
}

private func profile(_ dictBody: String) -> Data {
    let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict>\(dictBody)</dict></plist>
        """
    return Data([0x30, 0x82, 0x0B]) + Data(plist.utf8) + Data([0x00, 0xA0])
}
