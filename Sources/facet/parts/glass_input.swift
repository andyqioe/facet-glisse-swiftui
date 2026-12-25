/// Takes one line of text or a number.

import SwiftUI

public struct GlassInput: View {
    private let _label: String
    @Binding private var _text: String
    private let _icon: Image?
    private let _trailing: String?
    private let _is_clearable: Bool

    @FocusState private var _has_focus: Bool

    /// The field shows its label while it is empty. Use `trailing` for a unit, such as "degrees".
    /// Set the keyboard with the usual SwiftUI modifiers.
    public init(
        _ label: String,
        text: Binding<String>,
        icon: Image? = nil,
        trailing: String? = nil,
        is_clearable: Bool = false
    ) {
        _label = label
        __text = text
        _icon = icon
        _trailing = trailing
        _is_clearable = is_clearable
    }

    public var body: some View {
        InputField(
            label: _label,
            text: $_text,
            icon: _icon,
            trailing: _trailing,
            is_clearable: _is_clearable,
            has_focus: $_has_focus
        )
    }
}
