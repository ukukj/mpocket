import Foundation

public enum Won {
    public static let maxAmount = 9_999_999_999

    public static func full(_ won: Int) -> String {
        grouped(won) + "원"
    }

    public static func compact(_ won: Int) -> String {
        won < 10_000 ? full(won) : grouped(won / 10_000) + "만"
    }

    public static func grouped(_ won: Int) -> String {
        NumberText.grouped(won)
    }

    public static func parse(_ text: String) -> Int? {
        NumberText.positiveInt(text, unit: "원", max: maxAmount)
    }
}

public enum Meso {
    public static let maxEok = 9_999_999

    public static func eokNumber(_ eok: Int) -> String {
        NumberText.grouped(eok)
    }

    public static func eokText(_ eok: Int) -> String {
        eokNumber(eok) + "억"
    }

    public static func parseEok(_ text: String) -> Int? {
        NumberText.positiveInt(text, unit: "억", max: maxEok)
    }
}

private enum NumberText {
    static let formatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.groupingSeparator = ","
        formatter.groupingSize = 3
        return formatter
    }()

    static func grouped(_ value: Int) -> String {
        formatter.string(from: NSNumber(value: value))!
    }

    static func positiveInt(_ text: String, unit: String, max: Int) -> Int? {
        var body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if body.hasSuffix(unit) {
            body = String(body.dropLast(unit.count)).trimmingCharacters(in: .whitespaces)
        }
        body.removeAll { $0 == "," }
        guard let value = Int(body), (1...max).contains(value) else {
            return nil
        }
        return value
    }
}
