/// Selects one of 2 to 5 items that are side by side.

import SwiftUI

public struct GlassSegmentedControl<Value: Hashable>: View {
    private let _label: String
    private let _items: [GlassItem<Value>]
    @Binding private var _selection: Value

    /// Use labels of one word, and make them about equally long. `label` is the name of the control for VoiceOver.
    public init(_ label: String, items: [GlassItem<Value>], selection: Binding<Value>) {
        _label = label
        _items = items
        __selection = selection
    }

    public var body: some View {
        ItemRow(label: _label, items: _items, selection: $_selection, look: _LOOK) { item in
            Text(item.label).text_style(.NOTE).fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 4)
        }
    }
}

private let _LOOK = RowLook(
    item_width: 96,
    min_height: 36,
    bar_inset: 0,
    thumb_inset: 2,
    thumb: .IVORY,
    lit_label: .UMBER,
    held_label: .IVORY
)
