/// Sets a value with a drag.

import SwiftUI

public struct GlassSlider: View {
    private let _label: String
    @Binding private var _value: Double
    private let _range: ClosedRange<Double>
    private let _step: Double?

    @State private var _width = 0.0
    /// nil at rest.
    @State private var _grip: _Grip?
    @Environment(\.isEnabled) private var _is_enabled

    private static let _HEIGHT = 44.0
    private static let _TRACK_HEIGHT = 6.0
    private static let _THUMB_SIZE = CGSize(width: 36, height: 24)
    private static let _GROWTH = CGSize(width: 22, height: 14)
    /// A finger that comes down nearer than this takes the thumb.
    private static let _REACH = 26.0

    /// `label` is the name of the slider for VoiceOver. Without a step, all values of the range are possible.
    public init(_ label: String, value: Binding<Double>, in range: ClosedRange<Double> = 0...1, step: Double? = nil) {
        _label = label
        __value = value
        _range = range
        _step = step
    }

    public var body: some View {
        ThumbTrack(position: _position, hold: _grip?.hold) { position, lift in
            let middle = _find_middle(position)
            _draw_track(middle).modifier(ThumbLens(frame: _place_thumb(middle), growth: Self._GROWTH, lift: lift))
        }
        .onGeometryChange(for: Double.self) { $0.size.width } action: { _width = $0 }
        .overlay { HoldArea(on_change: _follow, on_end: _drop) }
        .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityRepresentation { _voice_slider.frame(height: Self._HEIGHT) }
    }

    /// The gold part ends below the middle of the thumb.
    private func _draw_track(_ middle: Double) -> some View {
        Plate()
            .foregroundStyle(Tint.GROOVE)
            .overlay(alignment: .leading) { Plate().foregroundStyle(Tint.GOLD).frame(width: middle) }
            .frame(height: Self._TRACK_HEIGHT)
            .frame(height: Self._HEIGHT)
    }

    private func _place_thumb(_ middle: Double) -> CGRect {
        let size = Self._THUMB_SIZE
        return CGRect(x: middle - size.width / 2, y: (Self._HEIGHT - size.height) / 2, width: size.width, height: size.height)
    }

    /// Without a fixed height, this slider takes all of the free space below it.
    @ViewBuilder
    private var _voice_slider: some View {
        if let _step {
            Slider(value: $_value, in: _range, step: _step) { Text(_label) }
        } else {
            Slider(value: $_value, in: _range) { Text(_label) }
        }
    }

    // MARK: - Positions

    private var _span: Double {
        max(_range.upperBound - _range.lowerBound, .ulpOfOne)
    }

    /// The middle of the thumb moves this far.
    private var _travel: Double {
        max(_width - Self._THUMB_SIZE.width, 1)
    }

    private func _find_middle(_ position: Double) -> Double {
        Self._THUMB_SIZE.width / 2 + position * _travel
    }

    /// Where the thumb is: 0 is the left end, and 1 is the right end. A finger moves it freely, also between two steps.
    private var _position: Double {
        let position = _grip.map(_read_finger) ?? (_value - _range.lowerBound) / _span
        return min(max(position, 0), 1)
    }

    private func _read_finger(_ grip: _Grip) -> Double {
        (grip.hold.spot.x - grip.gap - Self._THUMB_SIZE.width / 2) / _travel
    }

    private func _follow(_ hold: Hold) {
        _grip = _Grip(gap: _grip?.gap ?? _find_gap(hold.start), first_value: _grip?.first_value ?? _value, hold: hold)
        _set_value(_position * _span)
    }

    /// The thumb stays below the finger. Away from the thumb, it first goes to the finger.
    private func _find_gap(_ spot: CGPoint) -> Double {
        let gap = spot.x - _find_middle(_position)
        return abs(gap) < Self._REACH ? gap : 0
    }

    private func _drop(_ hold: Hold?) {
        if hold == nil, let _grip { _value = _grip.first_value }
        _grip = nil
    }

    /// `length` is the way from the start of the range.
    private func _set_value(_ length: Double) {
        let steps = _step.map { (length / $0).rounded() * $0 } ?? length
        _value = min(_range.lowerBound + steps, _range.upperBound)
    }
}

/// How the finger holds the thumb.
private struct _Grip {
    /// From the middle of the thumb to the finger.
    let gap: Double
    /// This value comes back when the page takes the finger.
    let first_value: Double
    let hold: Hold
}
