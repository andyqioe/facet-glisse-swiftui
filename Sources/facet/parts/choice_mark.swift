/// The box of a checkbox and the circle of a radio button, with the text beside it.

import SwiftUI

struct ChoiceRow<Mark: View>: View {
    let label: String
    let is_on: Bool
    /// The outline of the box. Half of its size makes a circle.
    let radius: Double
    @ViewBuilder let mark: Mark
    @Environment(\.glass_settings) private var _settings

    private static var _SIZE: Double { 22 }

    var body: some View {
        HStack(spacing: Gap.LINE) {
            GlassShape(radius: radius, corner: _settings.corner)
                .fill(is_on ? Tint.GOLD : Tint.GROOVE)
                .strokeBorder(Tint.IVORY.fade(is_on ? 0 : 0.35), lineWidth: 1)
                .overlay { mark.foregroundStyle(Tint.UMBER).opacity(is_on ? 1 : 0) }
                .frame(width: Self._SIZE, height: Self._SIZE)
            Text(label)
        }
        .frame(minHeight: MIN_TOUCH, alignment: .leading)
        .contentShape(.rect)
        .padding(.vertical, (Self._SIZE - MIN_TOUCH) / 2)
        .animation(.easeOut(duration: 0.15), value: is_on)
    }
}

/// The button is as light as the text. The box shows the change.
struct ChoiceStyle: ButtonStyle {
    @Environment(\.isEnabled) private var _is_enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.1 : 0)
            .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
    }
}
