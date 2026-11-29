import SwiftUI

struct OutlinedText: View {
    private let text: String
    private let size: CGFloat
    private let fill: Color
    private let outline: Color
    private let outlineWidth: CGFloat
    private let drop: CGFloat

    init(
        _ text: String, size: CGFloat, fill: Color = .white, outline: Color, outlineWidth: CGFloat = 2,
        drop: CGFloat = 0
    ) {
        self.text = text
        self.size = size
        self.fill = fill
        self.outline = outline
        self.outlineWidth = outlineWidth
        self.drop = drop
    }

    var body: some View {
        Text(text)
            .font(.maple(.bold, size: size))
            .foregroundStyle(fill)
            .fixedSize()
            .mapleOutline(outline, width: outlineWidth, drop: drop)
    }
}

extension View {
    func mapleOutline(_ color: Color, width: CGFloat, drop: CGFloat = 0) -> some View {
        background {
            ZStack {
                if drop > 0 {
                    silhouette(color).offset(y: drop)
                }
                ForEach(0..<8, id: \.self) { index in
                    let angle = Double(index) * .pi / 4
                    silhouette(color).offset(x: cos(angle) * width, y: sin(angle) * width)
                }
            }
            .accessibilityHidden(true)
        }
    }

    /** foregroundStyle 은 이모지 색을 못 바꿔서 모양으로 가려 칠함 */
    private func silhouette(_ color: Color) -> some View {
        color.mask { self }
    }

    func mapleFrame<Fill: ShapeStyle>(
        fill: Fill, border: Color = Maple.border, borderWidth: CGFloat = 2, shadow: Color = Maple.shadow,
        depth: CGFloat = 3, cornerRadius: CGFloat = 10, innerRing: Bool = false
    ) -> some View {
        let inner = RoundedRectangle(cornerRadius: max(cornerRadius - borderWidth, 0))
        let outer = RoundedRectangle(cornerRadius: cornerRadius)
        return background {
            ZStack {
                inner.fill(fill)
                if innerRing {
                    inner.strokeBorder(Maple.windowInner, lineWidth: 2)
                }
            }
        }
        .clipShape(inner)
        .padding(borderWidth)
        .background(outer.fill(border))
        .background(outer.fill(shadow).offset(y: depth))
    }
}

struct MapleWindow<Content: View>: View {
    enum TitleBar {
        case regular
        case dialog
    }

    private let title: String
    private let trailing: String?
    private let titleBar: TitleBar
    private let content: Content

    init(
        title: String, trailing: String? = nil, titleBar: TitleBar = .regular, @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.trailing = trailing
        self.titleBar = titleBar
        self.content = content()
    }

    var body: some View {
        let isDialog = titleBar == .dialog
        let titleSize: CGFloat = isDialog ? 15 : 13
        VStack(spacing: 0) {
            HStack {
                OutlinedText(title, size: titleSize, outline: Maple.titleOutline, outlineWidth: 1)
                Spacer(minLength: 8)
                if let trailing {
                    OutlinedText(trailing, size: titleSize, outline: Maple.titleOutline, outlineWidth: 1)
                }
            }
            .padding(.horizontal, isDialog ? 12 : 10)
            .padding(.top, isDialog ? 7 : 4)
            .padding(.bottom, isDialog ? 8 : 5)
            .background(
                LinearGradient(colors: [Maple.titleTop, Maple.titleBottom], startPoint: .top, endPoint: .bottom)
            )
            .overlay(alignment: .bottom) {
                Maple.border.frame(height: 2)
            }
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .mapleFrame(fill: Maple.windowFill, innerRing: true)
    }
}

struct CoinIcon: View {
    private let size: CGFloat

    init(size: CGFloat = 14) {
        self.size = size
    }

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    stops: [
                        .init(color: Maple.coinLight, location: 0),
                        .init(color: Maple.coinMiddle, location: 0.55),
                        .init(color: Maple.coinDark, location: 1)
                    ],
                    center: UnitPoint(x: 0.35, y: 0.35),
                    startRadius: 0,
                    endRadius: size * 0.92
                )
            )
            .overlay(Circle().strokeBorder(Maple.coinRim, lineWidth: 1.5))
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct SkyBackground: View {
    var body: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                stops: [
                    .init(color: Maple.skyTop, location: 0),
                    .init(color: Maple.skyMiddle, location: 0.38),
                    .init(color: Maple.skyBottom, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            Cloud(width: 90, height: 26, puffs: [(14, -20, 40), (46, -12, 30)])
                .opacity(0.9)
                .padding(.top, 20)
                .padding(.trailing, 70)
            Cloud(width: 60, height: 18, puffs: [(12, -12, 26)])
                .opacity(0.7)
                .padding(.top, 58)
                .padding(.trailing, 18)
        }
        .accessibilityHidden(true)
    }
}

private struct Cloud: View {
    let width: CGFloat
    let height: CGFloat
    let puffs: [(x: CGFloat, y: CGFloat, diameter: CGFloat)]

    var body: some View {
        Capsule()
            .frame(width: width, height: height)
            .overlay(alignment: .topLeading) {
                ZStack(alignment: .topLeading) {
                    ForEach(puffs.indices, id: \.self) { index in
                        let puff = puffs[index]
                        Circle()
                            .frame(width: puff.diameter, height: puff.diameter)
                            .offset(x: puff.x, y: puff.y)
                    }
                }
            }
            .foregroundStyle(.white)
            .compositingGroup()
    }
}

struct MapleButtonStyle: ButtonStyle {
    enum Kind {
        case primary
        case secondary
        case danger
    }

    private let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
    }

    func makeBody(configuration: Configuration) -> some View {
        MapleButtonBody(kind: kind, configuration: configuration)
    }
}

/** ButtonStyle 은 isEnabled 를 직접 못 읽어서 따로 둠 */
private struct MapleButtonBody: View {
    let kind: MapleButtonStyle.Kind
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let pressed = configuration.isPressed
        label
            .font(.maple(.bold, size: 15))
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .mapleFrame(fill: fill, border: border, shadow: shadow, depth: pressed ? 1 : 3)
            .offset(y: pressed ? 2 : 0)
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(Rectangle())
    }

    @ViewBuilder
    private var label: some View {
        switch kind {
        case .primary, .danger:
            configuration.label
                .foregroundStyle(.white)
                .mapleOutline(Maple.titleOutline, width: 1)
        case .secondary:
            configuration.label
                .foregroundStyle(Maple.text)
        }
    }

    private var fill: LinearGradient {
        let colors: [Color]
        switch kind {
        case .primary:
            colors = [Maple.primaryTop, Maple.primaryBottom]
        case .secondary:
            colors = [Maple.windowFill, Maple.windowFill]
        case .danger:
            colors = [Maple.dangerTop, Maple.dangerBottom]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private var border: Color {
        switch kind {
        case .primary:
            return Maple.primaryBorder
        case .secondary:
            return Maple.border
        case .danger:
            return Maple.dangerBorder
        }
    }

    private var shadow: Color {
        kind == .danger ? Maple.dangerShadow : Maple.shadow
    }
}
