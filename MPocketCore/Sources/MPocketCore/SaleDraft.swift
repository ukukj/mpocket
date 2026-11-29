import Foundation

public enum MesoInput: Equatable, Sendable {
    case empty
    case valid(Int)
    case invalid
}

public struct SaleDraft: Equatable, Sendable {
    public var date: LocalDate
    public var amountText: String
    public var mesoText: String

    public init(date: LocalDate) {
        self.date = date
        amountText = ""
        mesoText = ""
    }

    public init(record: SaleRecord) {
        date = record.date
        amountText = Won.grouped(record.amountWon)
        mesoText = record.mesoEok.map(Meso.eokNumber) ?? ""
    }

    public var amountWon: Int? {
        Won.parse(amountText)
    }

    public var mesoInput: MesoInput {
        if mesoText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .empty
        }
        guard let eok = Meso.parseEok(mesoText) else {
            return .invalid
        }
        return .valid(eok)
    }

    public var canSave: Bool {
        amountWon != nil && mesoInput != .invalid
    }

    public var perEokPreview: Int? {
        guard let amount = amountWon else {
            return nil
        }
        return Pricing.perEokWon(amountWon: amount, mesoEok: mesoEok)
    }

    public func makeRecord(id: UUID, createdAt: Date) -> SaleRecord? {
        guard canSave, let amount = amountWon else {
            return nil
        }
        return SaleRecord(
            id: id,
            date: date,
            amountWon: amount,
            mesoEok: mesoEok,
            createdAt: createdAt
        )
    }

    public mutating func clearForNext() {
        self = SaleDraft(date: date)
    }

    public static func formatAmountInput(_ raw: String) -> String {
        let compact = raw.filter { $0 != "," && !$0.isWhitespace }
        guard compact.allSatisfy({ $0.isASCII && $0.isNumber }) else {
            return raw
        }
        let digits = Array(compact.drop { $0 == "0" })
        var result = ""
        for (index, digit) in digits.enumerated() {
            if index > 0 && (digits.count - index) % 3 == 0 {
                result.append(",")
            }
            result.append(digit)
        }
        return result
    }

    private var mesoEok: Int? {
        if case .valid(let eok) = mesoInput {
            return eok
        }
        return nil
    }
}
