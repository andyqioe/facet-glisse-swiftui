/// Follows one finger on a control. A quick swipe up or down still scrolls the page below the control.

import SwiftUI
import UIKit

/// The positions are in the space of the control.
struct Hold: Equatable {
    let start: CGPoint
    var spot: CGPoint
    /// False until the finger moves sideways. Thus it is false for a tap.
    var is_drag = false

    var shift: Double {
        spot.x - start.x
    }
}

/// Lies above the picture of a control, and gets all of its touches. The picture cannot get them, because its layer effect
/// moves its touch area away from the place that the reader sees.
struct HoldArea: UIViewRepresentable {
    let on_change: (Hold) -> Void
    /// Gets nil when the page takes the finger.
    let on_end: (Hold?) -> Void

    func makeUIView(context: Context) -> HoldView {
        HoldView(area: self)
    }

    func updateUIView(_ view: HoldView, context: Context) {
        view.area = self
        view.isUserInteractionEnabled = context.environment.isEnabled
    }
}

final class HoldView: UIView, UIGestureRecognizerDelegate {
    var area: HoldArea
    private var _hold: Hold?
    private var _start_time = 0.0

    /// After this time, the finger belongs to the control.
    private static let _CLAIM_SECONDS = 0.15
    private static let _DRAG_START = 4.0
    private static let _SCROLL_START = 10.0

    init(area: HoldArea) {
        self.area = area
        super.init(frame: .zero)
        let gesture = UILongPressGestureRecognizer(target: self, action: #selector(_follow))
        gesture.minimumPressDuration = 0
        gesture.allowableMovement = .greatestFiniteMagnitude
        gesture.delegate = self
        addGestureRecognizer(gesture)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Facet does not use storyboards.")
    }

    func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        !_is_owner
    }

    /// False while no finger is on the control. Thus the page can start to scroll together with this gesture.
    private var _is_owner: Bool {
        guard let _hold else { return false }
        return _hold.is_drag || CACurrentMediaTime() - _start_time > Self._CLAIM_SECONDS
    }

    @objc private func _follow(_ gesture: UILongPressGestureRecognizer) {
        let spot = gesture.location(in: self)
        switch gesture.state {
        case .began:
            _start(at: spot)
        case .changed:
            guard let hold = _move(to: spot) else { return _let_go(gesture) }
            area.on_change(hold)
        case .ended:
            _end(_hold)
        case .possible, .cancelled, .failed:
            _end(nil)
        @unknown default:
            _end(nil)
        }
    }

    private func _start(at spot: CGPoint) {
        let hold = Hold(start: spot, spot: spot)
        _hold = hold
        _start_time = CACurrentMediaTime()
        area.on_change(hold)
    }

    /// Returns nil when the movement is a scroll of the page.
    private func _move(to spot: CGPoint) -> Hold? {
        guard var next = _hold else { return nil }
        let shift_y = abs(spot.y - next.start.y)
        let is_scroll = shift_y > Self._SCROLL_START && shift_y > abs(spot.x - next.start.x) + Self._DRAG_START
        if is_scroll && !_is_owner { return nil }
        next.spot = spot
        next.is_drag = next.is_drag || abs(next.shift) > Self._DRAG_START
        _hold = next
        return next
    }

    private func _end(_ hold: Hold?) {
        _hold = nil
        area.on_end(hold)
    }

    /// The gesture then ends with the state `cancelled`.
    private func _let_go(_ gesture: UIGestureRecognizer) {
        gesture.isEnabled = false
        gesture.isEnabled = true
    }
}
