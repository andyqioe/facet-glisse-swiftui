import facet
import SwiftUI

/// Each tab shows a different part of the room.
struct TabBarExample: View {
    @Binding var scene: RoomScene
    @State private var _view = _View.CRYSTAL

    var body: some View {
        GlassTabBar(
            "View",
            items: [
                GlassItem("Wall", value: _View.WALL, icon: Image(systemName: "photo")),
                GlassItem("Crystal", value: .CRYSTAL, icon: Image(systemName: "diamond")),
                GlassItem("Shards", value: .SHARDS, icon: Image(systemName: "sparkles")),
            ],
            selection: $_view
        )
        .onChange(of: _view) { _move_crystal() }
    }

    private func _move_crystal() {
        scene.place = _view.place
        scene.zoom = _view.zoom
    }
}

private enum _View {
    case WALL, CRYSTAL, SHARDS

    var place: Double {
        switch self {
        case .WALL: 0.8
        case .CRYSTAL: 0.55
        case .SHARDS: 1.3
        }
    }

    var zoom: Double {
        switch self {
        case .WALL: 0.6
        case .CRYSTAL: 0.85
        case .SHARDS: 1.6
        }
    }
}

struct SidebarExample: View {
    @Binding var turn: Double
    @State private var _is_open = false

    var body: some View {
        GlassSidebar("Crystal", groups: [SidebarGroup("Sides", items: SIDES)], selection: $turn, is_open: $_is_open) {
            GlassButton("Show the sides") { _is_open = true }
        }
    }
}
