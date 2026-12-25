import facet
import SwiftUI

struct DialogExample: View {
    @Binding var scene: RoomScene
    @State private var _is_open = false

    var body: some View {
        GlassButton(scene.is_lamp_on ? "Turn off the lamp…" : "Turn on the lamp", run: _press)
            .glass_dialog(
                "Turn off the lamp?",
                is_open: $_is_open,
                message: "The shards go away until you turn the lamp on again.",
                actions: [GlassAction("Cancel", role: .cancel), GlassAction("Turn off") { scene.is_lamp_on = false }]
            )
    }

    /// Only the action that makes the room dark needs a question.
    private func _press() {
        if scene.is_lamp_on { _is_open = true }
        scene.is_lamp_on = true
    }
}

struct ModalExample: View {
    @Binding var turn: Double
    @State private var _is_open = false
    @State private var _name = ""
    @State private var _is_shared = true

    var body: some View {
        GlassButton("New scene…") { _is_open = true }
            .glass_modal("New scene", is_open: $_is_open, actions: [GlassAction("Cancel", role: .cancel), GlassAction("Save")]) {
                VStack(spacing: Gap.LINE) {
                    GlassInput("Name of the scene", text: $_name)
                    HStack {
                        Text("Side of the crystal")
                        Spacer()
                        GlassSelect("Side of the crystal", items: SIDES, selection: $turn)
                    }
                    GlassSwitch("Share the scene", is_on: $_is_shared)
                }
            }
    }
}

struct SheetExample: View {
    @Binding var scene: RoomScene
    @State private var _is_open = false

    var body: some View {
        GlassButton("Set the light…") { _is_open = true }
            .glass_sheet("Light", is_open: $_is_open) {
                VStack(alignment: .leading, spacing: Gap.LINE) {
                    GlassSwitch("Lamp", is_on: $scene.is_lamp_on)
                    Text("Turn of the crystal")
                    GlassSlider("Turn of the crystal", value: $scene.turn, in: 0...360, step: 1)
                    GlassButton("Done", variant: .FILLED) { _is_open = false }
                }
            }
    }
}
