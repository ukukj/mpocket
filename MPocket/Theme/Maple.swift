import SwiftUI

enum Maple {
    static let skyTop = Color(hex: 0x79C6F6)
    static let skyMiddle = Color(hex: 0xB9E4FF)
    static let skyBottom = Color(hex: 0xEAF7FF)

    static let windowFill = Color(hex: 0xFFF8E6)
    static let windowInner = Color(hex: 0xFFE6B0)
    static let border = Color(hex: 0x8A5A2B)
    static let shadow = Color(hex: 0x5E3A16)
    static let titleTop = Color(hex: 0xFFBE5C)
    static let titleBottom = Color(hex: 0xFF8F1F)
    static let titleOutline = Color(hex: 0x8A4A10)
    static let appTitleOutline = Color(hex: 0x6B3A10)

    static let text = Color(hex: 0x4A2A0C)
    static let subtext = Color(hex: 0x8A5A2B)
    static let slotLabel = Color(hex: 0xC2661A)
    static let divider = Color(hex: 0xE6CFA0)

    static let damage = Color(hex: 0xFFB800)
    static let damageOutline = Color(hex: 0x6B3300)

    static let bar = Color(hex: 0xFFD255)
    static let barBorder = Color(hex: 0xB07800)
    static let barNow = Color(hex: 0xFF8A1F)
    static let barNowBorder = Color(hex: 0x9A4500)
    static let chartBaseline = Color(hex: 0xC9A46A)

    static let quest = Color(hex: 0xFF8A1F)
    static let questBorder = Color(hex: 0x9A4500)
    static let questText = Color(hex: 0xC2410C)

    static let coinLight = Color(hex: 0xFFF1A8)
    static let coinMiddle = Color(hex: 0xFFC21A)
    static let coinDark = Color(hex: 0xD98E00)
    static let coinRim = Color(hex: 0xA86A00)

    static let primaryTop = Color(hex: 0xFFC66B)
    static let primaryBottom = Color(hex: 0xFF8A1F)
    static let primaryBorder = Color(hex: 0x7A3E00)

    static let dangerTop = Color(hex: 0xFF8A7A)
    static let dangerBottom = Color(hex: 0xE5483A)
    static let dangerBorder = Color(hex: 0x7A1E12)
    static let dangerShadow = Color(hex: 0x4E140C)

    static let inputBorder = Color(hex: 0xD9BE8A)
    static let inputFocus = Color(hex: 0xFF8A1F)
    static let placeholder = Color(hex: 0xC9B288)
    static let hint = Color(hex: 0xE06A00)
    static let error = Color(hex: 0xB42318)

    static let gaugeTop = Color(hex: 0xF4FF7A)
    static let gaugeMiddle = Color(hex: 0xC8E62C)
    static let gaugeBottom = Color(hex: 0x9CC31A)
    static let gaugeTrack = Color(hex: 0x4A3A2A)
    static let gaugeBorder = Color(hex: 0x6B3A10)
    static let gaugeTextOutline = Color(hex: 0x3A2A00)

    static let dim = Color(hex: 0x141E32).opacity(0.45)
}

enum MapleWeight: CaseIterable {
    case bold
    case light

    var postScriptName: String {
        switch self {
        case .bold:
            return "MaplestoryOTFBold"
        case .light:
            return "MaplestoryOTFLight"
        }
    }
}

extension Font {
    static func maple(_ weight: MapleWeight, size: CGFloat) -> Font {
        .custom(weight.postScriptName, fixedSize: size)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
