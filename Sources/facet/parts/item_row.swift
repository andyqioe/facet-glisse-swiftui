/// Items side by side, with one selected. GlassSegmentedControl and GlassTabBar share this row.
///
/// The selection slides between the items, and it follows a finger. While the reader holds it, it is a lens.

import SwiftUI

/// The sizes and colors of a row, in points.
struct RowLook {
    /// An item is not wider than this. It becomes narrower when there is no space.
    let item_width: Double
    let min_height: Double
    /// From the edge of the bar to the items.
    let bar_inset: Double
    /// From the edge of an item to the selection.
    let thumb_inset: Double
    let thumb: Tint
    /// The label below the selection.
    let lit_label: Tint
    /// The same label below the lens.
    let held_label: Tint
}

struct ItemRow<Value: Hashable, Face: View>: View {
    let label: String
    let items: [GlassItem<Value>]
    @Binding var selection: Value
    let look: RowLook
    @ViewBuilder let face: (GlassItem<Value>) -> Face

    /// nil at rest.
    @State private var _hold: Hold?
    @State private var _size = CGSize.zero
    @Environment(\.isEnabled) private var _is_enabled

    /// A held lens is larger than the selection.
    private static var _GROWTH: CGSize { CGSize(width: 24, height: 16) }

    var body: some View {
        ThumbTrack(position: _position, hold: _hold) { position, lift in
            _draw_row(_place_thumb(position), lift: lift)
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { _size = $0 }
        .overlay { HoldArea(on_change: { _hold = $0 }, on_end: _drop) }
        .padding(look.bar_inset)
        .background { Pane(kind: .CONTROL, radius: _size.height / 2 + look.bar_inset, is_lit: _hold != nil) }
        .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityHidden(true)
        .overlay { _voice_items }
        .environment(\.layoutDirection, .leftToRight)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    // MARK: - The picture

    /// The color below the selection goes away while the lens comes. Halfway, the label changes too, thus it is always easy to read.
    private func _draw_row(_ thumb: CGRect, lift: Double) -> some View {
        ZStack {
            _list_faces(.IVORY).mask { _punch_hole(thumb) }
            _list_faces(lift > 0.5 ? look.held_label : look.lit_label).mask(alignment: .topLeading) { _draw_thumb(thumb) }
        }
        .modifier(ThumbLens(frame: thumb, growth: Self._GROWTH, lift: lift, has_face: false))
        .background(alignment: .topLeading) { _draw_thumb(thumb).foregroundStyle(look.thumb).opacity(1 - lift) }
    }

    private func _list_faces(_ tint: Tint) -> some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                face(item).frame(maxWidth: look.item_width, minHeight: look.min_height)
            }
        }
        .foregroundStyle(tint)
    }

    private func _draw_thumb(_ frame: CGRect) -> some View {
        Plate().frame(width: frame.width, height: frame.height).offset(x: frame.minX, y: frame.minY)
    }

    /// All of the row without the part below the selection.
    private func _punch_hole(_ frame: CGRect) -> some View {
        Rectangle()
            .overlay(alignment: .topLeading) { _draw_thumb(frame).blendMode(.destinationOut) }
            .compositingGroup()
    }

    // MARK: - Positions

    private var _item_width: Double {
        max(_size.width / Double(max(items.count, 1)), 1)
    }

    /// Where the selection is, counted in items. It goes below the finger, and then it moves with it.
    private var _position: Double {
        guard let _hold else { return Double(items.firstIndex { $0.value == selection } ?? 0) }
        let first = (_hold.start.x / _item_width).rounded(.down)
        let position = first + (_hold.is_drag ? _hold.shift / _item_width : 0)
        return max(min(position, Double(items.count - 1)), 0)
    }

    private func _place_thumb(_ position: Double) -> CGRect {
        let slot = CGRect(x: position * _item_width, y: 0, width: _item_width, height: _size.height)
        return slot.insetBy(dx: look.thumb_inset, dy: look.thumb_inset)
    }

    /// nil comes when the page takes the finger. Then nothing changes.
    private func _drop(_ hold: Hold?) {
        let index = Int(_position.rounded())
        _hold = nil
        guard hold != nil, items.indices.contains(index) else { return }
        selection = items[index].value
    }

    // MARK: - The names for people who cannot see the row

    private var _voice_items: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                Color.clear
                    .accessibilityElement()
                    .accessibilityLabel(item.label)
                    .accessibilityAddTraits(item.value == selection ? [.isButton, .isSelected] : .isButton)
                    .accessibilityAction { selection = item.value }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
        .allowsHitTesting(false)
    }
}
