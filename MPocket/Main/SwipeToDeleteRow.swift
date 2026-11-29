import SwiftUI
import UIKit

struct SwipeToDeleteRow<Content: View>: View {
    private let onTap: () -> Void
    private let onConfirmedDelete: () -> Void
    private let content: Content

    @State private var openOffset: CGFloat = 0
    @State private var panWidth: CGFloat = 0
    @State private var confirmingDelete = false
    /** 제스처가 취소돼도 onEnded 없이 원래대로 돌아오도록 GestureState 에 둠 */
    @GestureState(resetTransaction: Transaction(animation: Swipe.snap))
    private var legacyDrag: LegacyDrag?

    init(
        onTap: @escaping () -> Void, onConfirmedDelete: @escaping () -> Void, @ViewBuilder content: () -> Content
    ) {
        self.onTap = onTap
        self.onConfirmedDelete = onConfirmedDelete
        self.content = content()
    }

    var body: some View {
        let offset = min(0, openOffset + panWidth + (legacyDrag?.width ?? 0))
        let row = ZStack(alignment: .trailing) {
            if offset < 0 {
                deleteButton
            }
            content
                .background(offset < 0 ? Maple.windowFill : Color.clear)
                .offset(x: offset)
        }
        .clipped()
        .contentShape(Rectangle())
        .onTapGesture {
            if openOffset < 0 {
                withAnimation(Swipe.snap) {
                    openOffset = 0
                }
            } else {
                onTap()
            }
        }

        Group {
            if #available(iOS 18.0, *) {
                // iOS 18 부터 SwiftUI DragGesture 는 simultaneous 여도 행에서 시작한 세로 스크롤을 막음
                row.gesture(HorizontalPan(onChange: { panWidth = $0 }, onEnd: finishPan))
            } else {
                row.simultaneousGesture(legacyDragGesture)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: "삭제") {
            confirmingDelete = true
        }
        .confirmationDialog("이 기록을 지울까?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("삭제", role: .destructive) {
                onConfirmedDelete()
            }
            Button("취소", role: .cancel) {}
        }
    }

    private var deleteButton: some View {
        Button("삭제") {
            confirmingDelete = true
        }
        .buttonStyle(MapleButtonStyle(.danger))
        .frame(width: Swipe.openWidth - 14)
        .padding(.trailing, 10)
    }

    private func finishPan(_ end: PanEnd) {
        withAnimation(Swipe.snap) {
            if case .ended(let width) = end {
                openOffset = Swipe.restingOffset(after: openOffset + width)
            }
            panWidth = 0
        }
    }

    private var legacyDragGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .updating($legacyDrag) { value, state, _ in
                let isHorizontal = state?.isHorizontal ?? Swipe.isHorizontal(value.translation)
                state = LegacyDrag(isHorizontal: isHorizontal, translation: value.translation.width)
            }
            .onEnded { value in
                guard Swipe.isHorizontal(value.translation) else {
                    return
                }
                withAnimation(Swipe.snap) {
                    openOffset = Swipe.restingOffset(after: openOffset + value.translation.width)
                }
            }
    }
}

private enum Swipe {
    static let openThreshold: CGFloat = 60
    static let openWidth: CGFloat = 72
    static let snap = Animation.easeOut(duration: 0.2)

    static func restingOffset(after offset: CGFloat) -> CGFloat {
        offset < -openThreshold ? -openWidth : 0
    }

    static func isHorizontal(_ translation: CGSize) -> Bool {
        abs(translation.width) > abs(translation.height)
    }
}

private enum PanEnd {
    case ended(CGFloat)
    case cancelled
}

@available(iOS 18.0, *)
private struct HorizontalPan: UIGestureRecognizerRepresentable {
    let onChange: (CGFloat) -> Void
    let onEnd: (PanEnd) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let width = recognizer.translation(in: recognizer.view).x
        switch recognizer.state {
        case .began, .changed:
            onChange(width)
        case .ended:
            onEnd(.ended(width))
        case .cancelled, .failed:
            onEnd(.cancelled)
        default:
            break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else {
                return false
            }
            let translation = pan.translation(in: pan.view)
            return Swipe.isHorizontal(CGSize(width: translation.x, height: translation.y))
        }
    }
}

private struct LegacyDrag {
    let isHorizontal: Bool
    let translation: CGFloat

    var width: CGFloat {
        isHorizontal ? translation : 0
    }
}
