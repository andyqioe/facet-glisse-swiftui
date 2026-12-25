/// Turns one thing on or off, immediately.

import SwiftUI

public struct GlassSwitch: View {
    private let _label: String
    @Binding private var _is_on: Bool

    /// Write what is on, such as "Lamp". Do not write a question.
    public init(_ label: String, is_on: Binding<Bool>) {
        _label = label
        __is_on = is_on
    }

    public var body: some View {
        HStack(spacing: 0) {
            Text(_label)
                .frame(maxWidth: .infinity, minHeight: MIN_TOUCH, alignment: .leading)
                .contentShape(.rect)
                .onTapGesture { _is_on.toggle() }
            _SwitchTrack(is_on: $_is_on)
        }
        .accessibilityRepresentation { Toggle(_label, isOn: $_is_on) }
    }
}

private struct _SwitchTrack: View {
    @Binding var is_on: Bool

    /// nil at rest.
    @State private var _hold: Hold?
    @Environment(\.isEnabled) private var _is_enabled

    private static let _SIZE = CGSize(width: 62, height: 28)
    private static let _THUMB_SIZE = CGSize(width: 38, height: 24)
    private static let _GROWTH = CGSize(width: 14, height: 10)
    private static let _TRAVEL = 20.0
    /// The thumb goes a little past the end of the track.
    private static let _STRETCH = 0.05

    var body: some View {
        ThumbTrack(position: _position, hold: _hold) { position, lift in
            _track.modifier(ThumbLens(frame: _place_thumb(position), growth: Self._GROWTH, lift: lift))
        }
        .padding(.vertical, 8)
        .overlay { HoldArea(on_change: { _hold = $0 }, on_end: _drop) }
        .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
        .environment(\.layoutDirection, .leftToRight)
        .sensoryFeedback(.selection, trigger: is_on)
    }

    private var _track: some View {
        let is_lit = _position > 0.5
        return Plate()
            .foregroundStyle(Tint.GROOVE)
            .overlay { Plate().foregroundStyle(Tint.GOLD).opacity(is_lit ? 1 : 0).thumb_spring(is_lit) }
            .frame(width: Self._SIZE.width, height: Self._SIZE.height)
    }

    /// Where the thumb is: 0 is off, and 1 is on.
    private var _position: Double {
        let rest = is_on ? 1.0 : 0
        guard let _hold, _hold.is_drag else { return rest }
        let position = rest + _hold.shift / Self._TRAVEL
        let inside = min(max(position, 0), 1)
        return inside + (position - inside) * Self._STRETCH
    }

    private func _place_thumb(_ position: Double) -> CGRect {
        let size = Self._THUMB_SIZE
        let middle = CGPoint(x: Self._SIZE.width / 2 + (position - 0.5) * Self._TRAVEL, y: Self._SIZE.height / 2)
        return CGRect(x: middle.x - size.width / 2, y: middle.y - size.height / 2, width: size.width, height: size.height)
    }

    /// nil comes when the page takes the finger. Then nothing changes.
    private func _drop(_ hold: Hold?) {
        let position = _position
        _hold = nil
        guard let hold else { return }
        is_on = hold.is_drag ? position > 0.5 : !is_on
    }
}

let DISABLED_OPACITY = 0.35
