/// Shows how much of a task is complete.

import SwiftUI

public struct GlassProgress: View {
    private let _label: String
    private let _value: Double?
    private let _total: Double

    /// Give nil when you do not know the value. The bar then moves until you do.
    public init(_ label: String, value: Double?, total: Double = 1) {
        _label = label
        _value = value
        _total = total
    }

    public var body: some View {
        Rectangle()
            .fill(Tint.GROOVE)
            .overlay { _bar }
            .mask { Plate() }
            .frame(height: 6)
            .accessibilityRepresentation { ProgressView(_label, value: _value, total: _total) }
    }

    @ViewBuilder
    private var _bar: some View {
        if let _value {
            let share = _value / max(_total, .ulpOfOne)
            _Bar(start: 0, end: min(max(share, 0), 1)).fill(Tint.GOLD).animation(.easeOut(duration: 0.3), value: share)
        } else {
            _RunningBar()
        }
    }
}

/// The bar goes from the left end to the right end, again and again.
private struct _RunningBar: View {
    @State private var _is_at_end = false

    private static let _WIDTH = 0.4
    private static let _RUN_SECONDS = 1.4

    var body: some View {
        _Bar(start: _is_at_end ? 1 : -Self._WIDTH, end: _is_at_end ? 1 + Self._WIDTH : 0)
            .fill(Tint.GOLD)
            .animation(.easeInOut(duration: Self._RUN_SECONDS).repeatForever(autoreverses: false), value: _is_at_end)
            .onAppear { _is_at_end = true }
    }
}

/// A part of the track. 0 is the left end, and 1 is the right end.
private struct _Bar: Shape {
    var start: Double
    var end: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(start, end) }
        set { (start, end) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        let frame = CGRect(x: rect.width * start, y: 0, width: rect.width * (end - start), height: rect.height)
        return Path(roundedRect: frame, cornerRadius: rect.height / 2)
    }
}
