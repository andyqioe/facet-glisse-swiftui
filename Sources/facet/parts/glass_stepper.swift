/// Makes a number larger or smaller, one step at a time.

import SwiftUI

public struct GlassStepper: View {
    private let _label: String
    @Binding private var _value: Double
    private let _range: ClosedRange<Double>
    private let _step: Double

    /// It does not show the number. Write the number beside it.
    public init(_ label: String, value: Binding<Double>, in range: ClosedRange<Double>, step: Double = 1) {
        _label = label
        __value = value
        _range = range
        _step = step
    }

    public var body: some View {
        HStack(spacing: 0) {
            _draw_button("minus", change: -_step)
            Rectangle().fill(Tint.IVORY.fade(0.2)).frame(width: 1, height: 18)
            _draw_button("plus", change: _step)
        }
        .background { Pane(kind: .CONTROL, radius: 16) }
        .sensoryFeedback(.selection, trigger: _value)
        .accessibilityRepresentation { Stepper(_label, value: $_value, in: _range, step: _step) }
    }

    /// The value changes again and again while the reader holds the button.
    private func _draw_button(_ icon: String, change: Double) -> some View {
        Button { _value = _find_next(change) } label: {
            Image(systemName: icon).font(.system(size: 14, weight: .semibold))
        }
        .buttonStyle(_StepStyle())
        .buttonRepeatBehavior(.enabled)
        .disabled(_find_next(change) == _value)
    }

    private func _find_next(_ change: Double) -> Double {
        min(max(_value + change, _range.lowerBound), _range.upperBound)
    }
}

private struct _StepStyle: ButtonStyle {
    @Environment(\.isEnabled) private var _is_enabled

    private static let _HEIGHT = 32.0

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
            .frame(width: 46, height: Self._HEIGHT)
            .background { Plate().foregroundStyle(Tint.LAYER_LIT).opacity(configuration.isPressed ? 1 : 0) }
            .frame(height: MIN_TOUCH)
            .contentShape(.rect)
            .padding(.vertical, (Self._HEIGHT - MIN_TOUCH) / 2)
    }
}
