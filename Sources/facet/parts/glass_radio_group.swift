/// Selects one item, and shows all items in a list.

import SwiftUI

public struct GlassRadioGroup<Value: Hashable>: View {
    private let _label: String
    private let _items: [GlassItem<Value>]
    @Binding private var _selection: Value

    /// Use it for 2 to 6 items. Use GlassSelect for more.
    public init(_ label: String, items: [GlassItem<Value>], selection: Binding<Value>) {
        _label = label
        _items = items
        __selection = selection
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Gap.LINE) {
            ForEach(_items) { item in
                let is_on = item.value == _selection
                Button { _selection = item.value } label: {
                    ChoiceRow(label: item.label, is_on: is_on, radius: 11) { Plate().frame(width: 8, height: 8) }
                }
                .buttonStyle(ChoiceStyle())
                .accessibilityAddTraits(is_on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: _selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(_label)
    }
}
