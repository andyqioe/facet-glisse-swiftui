/// Opens a window for a task with more than one field.

import SwiftUI

extension View {
    /// Put the main action last. Each action closes the modal.
    public func glass_modal(
        _ title: String,
        is_open: Binding<Bool>,
        actions: [GlassAction],
        @ViewBuilder content: @escaping () -> some View
    ) -> some View {
        let close = { is_open.wrappedValue = false }
        let plan = OverlayPlan(close: close, motion: { _ in GROW_IN_PLACE }) { board in
            AnyView(_Modal(title: title, actions: actions, close: close, board: board, content: content()))
        }
        return board_overlay(title, is_open: is_open.wrappedValue, plan: plan)
    }
}

private struct _Modal<Content: View>: View {
    let title: String
    let actions: [GlassAction]
    let close: () -> Void
    let board: BoardPlace
    let content: Content

    private static var _RADIUS: Double { 24 }
    private static var _MAX_WIDTH: Double { 520 }

    var body: some View {
        VStack(alignment: .leading, spacing: Gap.PART) {
            Text(title).text_style(.SUBHEAD).accessibilityAddTraits(.isHeader)
            ScrollView {
                content.frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollClipDisabled()
            .fixedSize(horizontal: false, vertical: true)
            ActionButtons(actions: actions, shape: .LABEL, close: close).frame(maxWidth: .infinity, alignment: .trailing)
        }
        .text_style(.LABEL)
        .overlay_card(title, kind: .WINDOW, radius: Self._RADIUS)
        .frame(width: min(Self._MAX_WIDTH, board.size.width - 2 * Gap.PART))
        .frame(width: board.size.width, height: board.size.height)
    }
}
