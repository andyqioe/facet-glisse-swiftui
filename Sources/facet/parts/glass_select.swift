/// Selects one item from the list of the system.

import SwiftUI

public struct GlassSelect<Value: Hashable>: View {
    private let _label: String
    private let _items: [GlassItem<Value>]
    @Binding private var _selection: Value

    @Environment(\.isEnabled) private var _is_enabled

    private static var _HEIGHT: Double { 40 }

    /// Use GlassCombobox when the list has more than about 15 items.
    public init(_ label: String, items: [GlassItem<Value>], selection: Binding<Value>) {
        _label = label
        _items = items
        __selection = selection
    }

    public var body: some View {
        Menu {
            Picker(_label, selection: $_selection) {
                ForEach(_items) { Text($0.label).tag($0.value) }
            }
        } label: {
            HStack(spacing: Gap.TIGHT) {
                Text(_items.first { $0.value == _selection }?.label ?? _label)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold))
            }
            .text_style(.LABEL)
            .foregroundStyle(Tint.IVORY)
            .padding(.horizontal, 16)
            .frame(minHeight: Self._HEIGHT)
            .contentShape(.rect)
        }
        .background { Pane(kind: .CONTROL, radius: Self._HEIGHT / 2) }
        .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
        .accessibilityLabel(_label)
        .accessibilityValue(_items.first { $0.value == _selection }?.label ?? "")
    }
}
