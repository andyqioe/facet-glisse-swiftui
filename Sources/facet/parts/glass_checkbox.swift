/// Selects one or more things in a list.

import SwiftUI

public struct GlassCheckbox: View {
    private let _label: String
    @Binding private var _is_on: Bool
    private let _is_mixed: Bool

    /// Set `is_mixed` for the box of a group when only some of its boxes are on.
    public init(_ label: String, is_on: Binding<Bool>, is_mixed: Bool = false) {
        _label = label
        __is_on = is_on
        _is_mixed = is_mixed
    }

    public var body: some View {
        Button { _is_on.toggle() } label: {
            ChoiceRow(label: _label, is_on: _is_on || _is_mixed, radius: 6.5) {
                Image(systemName: _is_mixed ? "minus" : "checkmark").font(.system(size: 12, weight: .bold))
            }
        }
        .buttonStyle(ChoiceStyle())
        .sensoryFeedback(.selection, trigger: _is_on)
        .accessibilityRepresentation { Toggle(_label, isOn: $_is_on).accessibilityValue(_describe_state()) }
    }

    private func _describe_state() -> String {
        if _is_mixed { return "Mixed" }
        return _is_on ? "On" : "Off"
    }
}
