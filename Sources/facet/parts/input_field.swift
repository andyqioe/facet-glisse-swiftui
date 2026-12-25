/// The field of GlassInput and GlassCombobox: an icon, one line of text, a clear button and a unit.

import SwiftUI

struct InputField: View {
    let label: String
    @Binding var text: String
    var icon: Image?
    var trailing: String?
    var is_clearable = false
    let has_focus: FocusState<Bool>.Binding

    @Environment(\.isEnabled) private var _is_enabled

    private static let _HEIGHT = 44.0

    var body: some View {
        HStack(spacing: 10) {
            icon?.font(.system(size: 15, weight: .medium)).opacity(0.7).accessibilityHidden(true)
            TextField(label, text: $text, prompt: Text(label).foregroundStyle(Tint.IVORY.fade(0.62)))
                .focused(has_focus)
                .accessibilityLabel(label)
            if is_clearable && !text.isEmpty { _clear_button }
            if let trailing { Text(trailing).foregroundStyle(Tint.IVORY_SOFT) }
        }
        .text_style(.LABEL)
        .padding(.horizontal, 16)
        .frame(minHeight: Self._HEIGHT)
        .background { Pane(kind: .CONTROL, radius: Self._HEIGHT / 2) }
        .overlay { _FocusRing(radius: Self._HEIGHT / 2, is_on: has_focus.wrappedValue) }
        .contentShape(.rect)
        .onTapGesture { has_focus.wrappedValue = true }
        .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
    }

    private var _clear_button: some View {
        Button("Clear \(label)", systemImage: "xmark.circle.fill") { text = "" }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .foregroundStyle(Tint.IVORY.fade(0.7))
            .frame(width: 28, height: Self._HEIGHT)
            .contentShape(.rect)
            .padding(.trailing, -6)
    }
}

/// The ring is ivory on umber. Thus it is easy to see on the wall and on a shard.
private struct _FocusRing: View {
    let radius: Double
    let is_on: Bool
    @Environment(\.glass_settings) private var _settings

    var body: some View {
        let shape = GlassShape(radius: radius, corner: _settings.corner)
        shape
            .stroke(Tint.UMBER, lineWidth: 5)
            .overlay { shape.stroke(Tint.IVORY, lineWidth: 2) }
            .opacity(is_on ? 1 : 0)
            .animation(.easeOut(duration: 0.15), value: is_on)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
