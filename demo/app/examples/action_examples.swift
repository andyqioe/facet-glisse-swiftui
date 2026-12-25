import facet
import SwiftUI

struct ButtonExample: View {
    @Binding var turn: Double

    var body: some View {
        VStack(spacing: Gap.TIGHT) {
            GlassButton("Turn the crystal", icon: Image(systemName: "arrow.clockwise"), variant: .FILLED) { turn += 60 }
            HStack(spacing: Gap.LINE) {
                GlassButton("Reset") { turn = 80 }
                GlassButton("Delete", role: .destructive)
                GlassButton("Save", is_loading: true)
            }
        }
    }
}

struct MenuExample: View {
    @Binding var turn: Double

    var body: some View {
        GlassMenu("Crystal", groups: [
            list_turns($turn),
            [GlassAction("Reset") { turn = 80 }, GlassAction("Delete", icon: Image(systemName: "trash"), role: .destructive)],
        ])
    }
}

struct ContextMenuExample: View {
    @Binding var turn: Double

    var body: some View {
        GlassContextMenu("Crystal", groups: [list_turns($turn), [GlassAction("Reset") { turn = 80 }]]) {
            GlassCard(padding: 48) { Text("Press and hold here") }
        }
    }
}

struct ToolbarExample: View {
    @Binding var scene: RoomScene

    var body: some View {
        GlassToolbar(
            "Crystal",
            note: "\(Int(scene.turn))°",
            leading: [list_turns($scene.turn, step: 45)],
            trailing: [[
                _choose("Morning", lamp: .MORNING, icon: "sunrise"),
                _choose("Noon", lamp: .NOON, icon: "sun.max"),
                _choose("Evening", lamp: .EVENING, icon: "moon"),
            ]]
        )
    }

    private func _choose(_ label: String, lamp: Lamp, icon: String) -> GlassAction {
        GlassAction(label, icon: Image(systemName: icon), is_on: scene.lamp == lamp) { scene.lamp = lamp }
    }
}
