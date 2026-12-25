/// Goes to one of the main views of an app.

import SwiftUI

public struct GlassTabBar<Value: Hashable>: View {
    private let _label: String
    private let _items: [GlassItem<Value>]
    @Binding private var _selection: Value

    /// Use 3 to 5 tabs, each with an icon and one word. Put the bar at the bottom edge.
    public init(_ label: String, items: [GlassItem<Value>], selection: Binding<Value>) {
        _label = label
        _items = items
        __selection = selection
    }

    public var body: some View {
        ItemRow(label: _label, items: _items, selection: $_selection, look: _LOOK) { item in
            VStack(spacing: 2) {
                item.icon?.font(.system(size: 21)).frame(height: 26)
                Text(item.label).text_style(.TINY).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 4)
        }
        .accessibilityAddTraits(.isTabBar)
    }
}

private let _LOOK = RowLook(
    item_width: 80,
    min_height: 54,
    bar_inset: 4,
    thumb_inset: 0,
    thumb: Tint(0x000000, alpha: 0.28),
    lit_label: .GOLD,
    held_label: .GOLD
)
