/// The buttons below a question or a form. The last action is the main action.

import SwiftUI

struct ActionButtons: View {
    let actions: [GlassAction]
    /// The buttons fill the line, or they are at its end.
    let shape: ButtonShape
    let close: () -> Void

    var body: some View {
        let is_stack = shape == .WIDE && actions.count > 2
        let layout = is_stack ? AnyLayout(VStackLayout(spacing: Gap.TIGHT)) : AnyLayout(HStackLayout(spacing: Gap.TIGHT))
        layout {
            ForEach(actions) { action in
                let is_main = action.id == actions.last?.id
                Button(role: action.role) {
                    close()
                    action.run()
                } label: {
                    Text(action.label)
                }
                .buttonStyle(GlassButtonStyle(paint: ButtonPaint(variant: is_main ? .FILLED : .GLASS, role: action.role), shape: shape))
            }
        }
    }
}
