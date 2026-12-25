import facet
import SwiftUI

struct StartPage: View {
    let open: (Page) -> Void

    var body: some View {
        PageLayout {
            Color.clear.allowsHitTesting(false)
        } card: {
            VStack(alignment: .leading, spacing: Gap.LINE) {
                Text("Facet").text_style(.TITLE).accessibilityAddTraits(.isHeader)
                Text("The Glisse components in a room with a cut crystal. The crystal breaks the light of a lamp into shards, and the glass bends them.")
                    .text_style(.BODY)
                HStack(spacing: Gap.TIGHT) {
                    GlassButton("See the parts", variant: .FILLED) { open(.PART(.ROOM)) }
                    GlassButton("Set the glass") { open(.GLASS) }
                }
                Text("Drag the crystal to turn it.").text_style(.NOTE).foregroundStyle(Tint.IVORY_SOFT)
            }
        }
    }
}
