/// Asks one question before an important action.

import SwiftUI

extension View {
    /// Put the question in `title`, and the effect of the action in `message`.
    /// Put the main action last, and use its verb: "Turn off", not "OK". Each action closes the dialog.
    /// Set `is_dismissible` to false when you must have an answer.
    public func glass_dialog(
        _ title: String,
        is_open: Binding<Bool>,
        message: String = "",
        is_dismissible: Bool = true,
        actions: [GlassAction]
    ) -> some View {
        let close = { is_open.wrappedValue = false }
        let plan = OverlayPlan(close: is_dismissible ? close : nil, motion: { _ in GROW_IN_PLACE }) { board in
            AnyView(_Dialog(title: title, message: message, actions: actions, close: close, board: board))
        }
        return board_overlay(title, is_open: is_open.wrappedValue, plan: plan)
    }
}

/// A dialog and a modal come from their own middle.
@MainActor var GROW_IN_PLACE: AnyTransition {
    .scale(scale: 0.9).combined(with: .opacity)
}

private struct _Dialog: View {
    let title: String
    let message: String
    let actions: [GlassAction]
    let close: () -> Void
    let board: BoardPlace

    private static let _RADIUS = 28.0
    private static let _MAX_WIDTH = 320.0

    var body: some View {
        VStack(alignment: .leading, spacing: Gap.TIGHT) {
            Text(title).text_style(.SUBHEAD).accessibilityAddTraits(.isHeader)
            if !message.isEmpty { Text(message).text_style(.LABEL) }
            ActionButtons(actions: actions, shape: .WIDE, close: close).padding(.top, Gap.TIGHT)
        }
        .fixedSize(horizontal: false, vertical: true)
        .overlay_card(title, kind: .SHEET, radius: Self._RADIUS)
        .frame(width: min(Self._MAX_WIDTH, board.size.width - 2 * Gap.GROUP))
        .frame(width: board.size.width, height: board.size.height)
    }
}

extension View {
    /// The glass, the shadow and the names of an overlay that asks for the attention of the reader.
    func overlay_card(_ title: String, kind: GlassKind, radius: Double, padding: Double = Gap.PART) -> some View {
        environment(\.is_on_glass, true)
            .padding(padding)
            .background { Pane(kind: kind, radius: radius) }
            .background { GlassShadow(radius: radius) }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(title)
            .accessibilityAddTraits(.isModal)
    }
}
