import facet
import SwiftUI

struct SliderExample: View {
    @Binding var height: Double

    var body: some View {
        GlassCard {
            VStack(spacing: 0) {
                HStack {
                    Text("Height of the lamp")
                    Spacer()
                    Text("\(Int(height))°").foregroundStyle(Tint.IVORY_SOFT)
                }
                GlassSlider("Height of the lamp", value: $height, in: 4...45, step: 1)
            }
        }
    }
}

struct StepperExample: View {
    @Binding var turn: Double

    var body: some View {
        GlassCard {
            HStack(spacing: Gap.GROUP) {
                Text("Turn: \(Int(turn))°")
                GlassStepper("Turn of the crystal", value: $turn, in: -360...360, step: 20)
            }
        }
    }
}

struct InputExample: View {
    @Binding var turn: Double
    @State private var _name = ""
    @State private var _degrees = "80"

    var body: some View {
        VStack(spacing: Gap.LINE) {
            GlassInput("Name of the scene", text: $_name, is_clearable: true)
            GlassInput("Turn of the crystal", text: $_degrees, trailing: "degrees").keyboardType(.numberPad)
        }
        .frame(maxWidth: 280)
        .onChange(of: _degrees) { turn = Double(_degrees) ?? 0 }
    }
}

struct SearchFieldExample: View {
    @State private var _query = ""

    private static let _FACETS = ["Table", "Crown", "Girdle", "Pavilion", "Culet", "Star facet", "Main facet"]

    var body: some View {
        let found = Self._FACETS.filter { _query.isEmpty || $0.localizedStandardContains(_query) }
        GlassCard {
            VStack(alignment: .leading, spacing: Gap.LINE) {
                GlassSearchField("Find a facet", text: $_query)
                Text(found.isEmpty ? "No facet has this name." : found.joined(separator: ", "))
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            }
        }
    }
}
