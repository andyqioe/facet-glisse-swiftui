/// Finds and selects one item in a long list while you type.

import SwiftUI

public struct GlassCombobox<Value: Hashable>: View {
    private let _label: String
    private let _items: [GlassItem<Value>]
    @Binding private var _selection: Value?
    private let _empty: String

    @State private var _query = ""
    @State private var _width = 0.0
    @FocusState private var _has_focus: Bool
    @ScaledMetric(relativeTo: .subheadline) private var _row_height = MIN_TOUCH

    private static var _MAX_HEIGHT: Double { 280 }

    /// Use `empty` to say what to do when no item agrees with the text.
    public init(_ label: String, items: [GlassItem<Value>], selection: Binding<Value?>, empty: String = "No item has this name.") {
        _label = label
        _items = items
        __selection = selection
        _empty = empty
    }

    public var body: some View {
        InputField(label: _label, text: _text, icon: Image(systemName: "chevron.up.chevron.down"), is_clearable: _has_focus, has_focus: $_has_focus)
            .autocorrectionDisabled()
            .onSubmit { _select(_query.isEmpty ? nil : _found.first) }
            .onChange(of: _has_focus) { _query = "" }
            .onGeometryChange(for: Double.self) { $0.size.width } action: { _width = $0 }
            .board_overlay(_label, is_open: _has_focus, plan: _plan)
            .accessibilityValue(_selected?.label ?? "")
    }

    private var _selected: GlassItem<Value>? {
        _items.first { $0.value == _selection }
    }

    private var _found: [GlassItem<Value>] {
        _items.filter { _query.isEmpty || $0.label.localizedStandardContains(_query) }
    }

    /// At rest, the field shows the selected item. While you type, it shows your text.
    private var _text: Binding<String> {
        Binding { _has_focus ? _query : _selected?.label ?? "" } set: { _query = $0 }
    }

    private var _plan: OverlayPlan {
        let rows_height = Double(max(_found.count, 1)) * _row_height + 2 * FloatingCard<EmptyView>.PADDING
        let close = { _has_focus = false }
        return .grow_card(size: CGSize(width: max(_width, 1), height: min(rows_height, Self._MAX_HEIGHT)), close: close) { place in
            FloatingCard(label: _label, place: place, close: close) { _list }
        }
    }

    private var _list: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            if _found.isEmpty {
                Text(_empty).text_style(.LABEL).padding(.horizontal, 12).frame(minHeight: _row_height)
            }
            ForEach(_found) { item in
                let is_on = item.value == _selection
                Button { _select(item) } label: {
                    HStack {
                        Text(item.label)
                        Spacer(minLength: 0)
                        if is_on { Image(systemName: "checkmark") }
                    }
                }
                .buttonStyle(RowStyle(is_on: is_on, height: _row_height))
                .accessibilityAddTraits(is_on ? .isSelected : [])
            }
        }
    }

    /// nil keeps the selection.
    private func _select(_ item: GlassItem<Value>?) {
        if let item { _selection = item.value }
        _has_focus = false
    }
}
