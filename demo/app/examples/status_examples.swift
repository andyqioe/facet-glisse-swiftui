import facet
import SwiftUI

struct ProgressExample: View {
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: Gap.LINE) {
                Text("18 of 23 facets are cut")
                GlassProgress("Cut facets", value: 18, total: 23)
                Text("The polish starts…").padding(.top, Gap.TIGHT)
                GlassProgress("Polish", value: nil)
            }
        }
    }
}

struct SpinnerExample: View {
    var body: some View {
        GlassCard {
            HStack(spacing: Gap.LINE) {
                GlassSpinner(size: .SMALL)
                GlassSpinner()
                GlassSpinner(size: .LARGE)
                Text("The next scene opens")
            }
        }
    }
}
