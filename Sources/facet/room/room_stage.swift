/// Connects a room with the glass in front of it. The views find it in the environment.

import SwiftUI

@MainActor
final class RoomStage {
    private weak var _room: RoomView?
    private let _panes = NSHashTable<PaneView>.weakObjects()

    var panes: [PaneView] {
        _panes.allObjects
    }

    func set_room(_ room: RoomView) {
        _room = room
    }

    func add_pane(_ pane: PaneView) {
        _panes.add(pane)
        refresh()
    }

    func remove_pane(_ pane: PaneView) {
        _panes.remove(pane)
    }

    /// The room then looks at each piece of glass before the next picture of the screen.
    func refresh() {
        _room?.setNeedsLayout()
    }
}

extension EnvironmentValues {
    @Entry var room_stage: RoomStage?
}
