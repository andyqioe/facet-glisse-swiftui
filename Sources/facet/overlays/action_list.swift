/// The card of a menu: groups of actions, with a line between two groups.

import SwiftUI

struct ActionList: View {
    let label: String
    let groups: [[GlassAction]]
    let place: CardPlace
    let row_height: Double
    let close: () -> Void

    private static let _LINE_MARGIN = 6.0
    private static let _WIDTH = 220.0

    /// The size of the card with all of its rows.
    static func measure(_ groups: [[GlassAction]], row_height: Double) -> CGSize {
        let rows = Double(groups.joined().count) * row_height
        let lines = Double(max(groups.count - 1, 0)) * (2 * _LINE_MARGIN + 1)
        return CGSize(width: _WIDTH, height: rows + lines + 2 * FloatingCard<EmptyView>.PADDING)
    }

    var body: some View {
        FloatingCard(label: label, place: place, close: close) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(groups.indices, id: \.self) { index in
                    if index > 0 { _line }
                    ForEach(groups[index]) { _draw_row($0) }
                }
            }
        }
    }

    private var _line: some View {
        Rectangle().fill(Tint.IVORY.fade(0.16)).frame(height: 1).padding(.horizontal, 11).padding(.vertical, Self._LINE_MARGIN)
    }

    /// The labels start on one line when an action of the menu has an icon.
    private func _draw_row(_ action: GlassAction) -> some View {
        let has_icons = groups.joined().contains { $0.icon != nil }
        return Button(role: action.role) {
            close()
            action.run()
        } label: {
            HStack(spacing: 10) {
                if has_icons { ZStack { action.icon }.frame(width: 22) }
                Text(action.label)
                Spacer(minLength: 0)
                if action.is_on { Image(systemName: "checkmark") }
            }
            .foregroundStyle(action.role == .destructive ? Tint.EMBER_SOFT : Tint.IVORY)
        }
        .buttonStyle(RowStyle(height: row_height))
        .accessibilityAddTraits(action.is_on ? .isSelected : [])
    }
}

/// One row of a menu, a list or a sidebar. It lights up while you press it.
struct RowStyle: ButtonStyle {
    var is_on = false
    var height = MIN_TOUCH
    @Environment(\.isEnabled) private var _is_enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .text_style(.LABEL)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
            .background {
                Plate(radius: 14)
                    .foregroundStyle(configuration.isPressed ? Tint.LAYER_LIT : Tint.LAYER)
                    .opacity(is_on || configuration.isPressed ? 1 : 0)
            }
            .contentShape(.rect)
            .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
    }
}
