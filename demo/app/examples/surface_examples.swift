import facet
import SwiftUI

struct RoomExample: View {
    @Binding var scene: RoomScene

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: Gap.LINE) {
                LampControl(lamp: $scene.lamp)
                Text("Turn of the crystal")
                GlassSlider("Turn of the crystal", value: $scene.turn, in: -360...360, step: 1)
            }
        }
    }
}

struct CardExample: View {
    var body: some View {
        VStack(spacing: Gap.LINE) {
            _draw_card(.DEFAULT, title: "Default", text: "For controls and short text.")
            _draw_card(.REGULAR, title: "Regular", text: "For long text. It has more frost.")
            GlassCard(.CLEAR) {
                Text("Clear").text_style(.TITLE).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func _draw_card(_ variant: CardVariant, title: String, text: String) -> some View {
        GlassCard(variant) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).text_style(.SUBHEAD)
                Text(text)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ScrollAreaExample: View {
    private static let _NOTES = [
        ("Morning", "The lamp is 21 degrees up. The large shards are on the wall beside the crystal."),
        ("Noon", "The lamp is 36 degrees up. The light goes down, and most of it lands on the plinth."),
        ("Evening", "The lamp is 6 degrees up. The shards go up the wall, and their fringes become wide."),
        ("Night", "The lamp is off. You see the crystal only in the light of the room."),
    ]

    var body: some View {
        GlassCard(.REGULAR, padding: 0) {
            GlassScrollArea {
                VStack(alignment: .leading, spacing: Gap.PART) {
                    ForEach(Self._NOTES, id: \.0) { title, text in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title).text_style(.SUBHEAD)
                            Text(text)
                        }
                    }
                }
                .padding(Gap.PART)
            }
            .frame(height: 220)
        }
    }
}
