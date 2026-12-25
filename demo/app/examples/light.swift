/// The parts of the scene that more than one example uses.

import facet
import SwiftUI

extension RoomScene {
    var is_lamp_on: Bool {
        get { power > 0 }
        set { power = newValue ? 1 : 0 }
    }

    /// The colored edges of the shards.
    var has_fringes: Bool {
        get { fire > 0 }
        set { fire = newValue ? 0.04 : 0 }
    }
}

struct LampControl: View {
    @Binding var lamp: Lamp

    var body: some View {
        GlassSegmentedControl(
            "Lamp",
            items: [GlassItem("Morning", value: Lamp.MORNING), GlassItem("Noon", value: .NOON), GlassItem("Evening", value: .EVENING)],
            selection: $lamp
        )
    }
}

/// The four sides of the crystal, and the turn that shows each side.
@MainActor let SIDES: [GlassItem<Double>] = [
    GlassItem("Front", value: 80),
    GlassItem("Right side", value: 170),
    GlassItem("Back", value: 260),
    GlassItem("Left side", value: 350),
]

/// Two actions that turn the crystal one step.
@MainActor
func list_turns(_ turn: Binding<Double>, step: Double = 60) -> [GlassAction] {
    [
        GlassAction("Turn left", icon: Image(systemName: "arrow.counterclockwise")) { turn.wrappedValue -= step },
        GlassAction("Turn right", icon: Image(systemName: "arrow.clockwise")) { turn.wrappedValue += step },
    ]
}
