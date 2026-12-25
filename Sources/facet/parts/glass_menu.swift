/// Shows a list of actions. It grows out of its button.

import SwiftUI

public struct GlassMenu: View {
    private let _label: String
    private let _icon: Image
    private let _groups: [[GlassAction]]

    @State private var _is_open = false
    @ScaledMetric(relativeTo: .subheadline) private var _row_height = MIN_TOUCH

    /// Each array is one group, and a line is between two groups. Put the action that people use most at the top.
    public init(_ label: String, icon: Image = Image(systemName: "ellipsis"), groups: [[GlassAction]]) {
        _label = label
        _icon = icon
        _groups = groups
    }

    public var body: some View {
        GlassButton(_label, icon: _icon, is_round: true) { _is_open = true }
            .board_overlay(_label, is_open: _is_open, plan: _plan)
    }

    private var _plan: OverlayPlan {
        let close = { _is_open = false }
        return .grow_card(size: ActionList.measure(_groups, row_height: _row_height), close: close) { place in
            ActionList(label: _label, groups: _groups, place: place, row_height: _row_height, close: close)
        }
    }
}
