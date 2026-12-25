/// Holds the title and the actions of a page, in groups of glass.

import SwiftUI

public struct GlassToolbar: View {
    private let _title: String
    private let _note: String
    private let _leading: [[GlassAction]]
    private let _trailing: [[GlassAction]]

    private static let _HEIGHT = 44.0

    /// Put actions that belong together in one array. They share one piece of glass. Each action must have an icon.
    /// The title has glass of its own, because a shard can land behind it.
    public init(_ title: String, note: String = "", leading: [[GlassAction]] = [], trailing: [[GlassAction]] = []) {
        _title = title
        _note = note
        _leading = leading
        _trailing = trailing
    }

    public var body: some View {
        HStack(spacing: Gap.TIGHT) {
            _draw_groups(_leading)
            _heading
            Spacer(minLength: 0)
            _draw_groups(_trailing)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(_title)
    }

    private var _heading: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(_title).text_style(.LABEL).fontWeight(.semibold)
            if !_note.isEmpty { Text(_note).text_style(.TINY).foregroundStyle(Tint.IVORY_SOFT) }
        }
        .lineLimit(1)
        .padding(.horizontal, 16)
        .frame(minHeight: Self._HEIGHT)
        .background { Pane(kind: .CONTROL, radius: Self._HEIGHT / 2) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func _draw_groups(_ groups: [[GlassAction]]) -> some View {
        ForEach(groups.indices, id: \.self) { index in
            HStack(spacing: 0) {
                ForEach(groups[index]) { action in
                    Button(role: action.role, action: action.run) { action.icon }
                        .buttonStyle(_ToolStyle(is_on: action.is_on))
                        .accessibilityLabel(action.label)
                        .accessibilityAddTraits(action.is_on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 4)
            .frame(minHeight: Self._HEIGHT)
            .background { Pane(kind: .CONTROL, radius: Self._HEIGHT / 2) }
        }
    }
}

private struct _ToolStyle: ButtonStyle {
    let is_on: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .medium))
            .frame(width: 40, height: 36)
            .background { Plate().foregroundStyle(Tint.LAYER_LIT).opacity(is_on || configuration.isPressed ? 1 : 0) }
            .animation(.easeOut(duration: 0.15), value: is_on)
            .frame(height: MIN_TOUCH)
            .contentShape(.rect)
    }
}
