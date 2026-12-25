/// Shows the actions for one object at the place of the finger.

import SwiftUI
import UIKit

public struct GlassContextMenu<Content: View>: View {
    private let _label: String
    private let _groups: [[GlassAction]]
    private let _content: Content

    /// Where the finger was when the menu opened. nil while the menu is closed.
    @State private var _spot: CGPoint?
    @ScaledMetric(relativeTo: .subheadline) private var _row_height = MIN_TOUCH

    /// It opens when you press and hold. Give the same actions a second place, because the reader cannot see that this menu is there.
    public init(_ label: String, groups: [[GlassAction]], @ViewBuilder content: () -> Content) {
        _label = label
        _groups = groups
        _content = content()
    }

    public var body: some View {
        _content
            .contentShape(.rect)
            .gesture(_RestGesture { _spot = $0 })
            .board_overlay(_label, is_open: _spot != nil, plan: _plan)
            .sensoryFeedback(.impact, trigger: _spot != nil) { $1 }
            .accessibilityActions {
                ForEach(_groups.flatMap(\.self)) { Button($0.label, action: $0.run) }
            }
    }

    private var _plan: OverlayPlan {
        let close = { _spot = nil }
        let size = ActionList.measure(_groups, row_height: _row_height)
        return .grow_card(size: size, close: close, find_source: _find_spot) { place in
            ActionList(label: _label, groups: _groups, place: place, row_height: _row_height, close: close)
        }
    }

    private func _find_spot(_ board: BoardPlace) -> CGRect {
        let spot = _spot ?? .zero
        return CGRect(x: board.source.minX + spot.x, y: board.source.minY + spot.y, width: 0, height: 0)
    }
}

/// Tells where a finger rests for half a second.
private struct _RestGesture: UIGestureRecognizerRepresentable {
    let on_rest: (CGPoint) -> Void

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        UILongPressGestureRecognizer()
    }

    func handleUIGestureRecognizerAction(_ gesture: UILongPressGestureRecognizer, context: Context) {
        guard gesture.state == .began else { return }
        on_rest(context.converter.localLocation)
    }
}
