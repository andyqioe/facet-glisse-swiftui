/// One action in a menu, in a toolbar or below a question.

import SwiftUI

public struct GlassAction: Identifiable {
    public let label: String
    let icon: Image?
    let role: ButtonRole?
    let is_on: Bool
    let run: () -> Void

    /// Start the label with a verb. `is_on` shows that the action has an effect now, such as the lamp that shines.
    public init(
        _ label: String,
        icon: Image? = nil,
        role: ButtonRole? = nil,
        is_on: Bool = false,
        run: @escaping () -> Void = {}
    ) {
        self.label = label
        self.icon = icon
        self.role = role
        self.is_on = is_on
        self.run = run
    }

    public var id: String {
        label
    }
}
