import facet
import SwiftUI

struct SwitchExample: View {
    @Binding var scene: RoomScene

    var body: some View {
        GlassCard {
            VStack(spacing: Gap.TIGHT) {
                GlassSwitch("Lamp", is_on: $scene.is_lamp_on)
                GlassSwitch("Colored fringes", is_on: $scene.has_fringes)
            }
        }
        .frame(maxWidth: 300)
    }
}

struct CheckboxExample: View {
    @Binding var scene: RoomScene

    var body: some View {
        let has_all = scene.is_lamp_on && scene.has_fringes
        let has_some = scene.is_lamp_on || scene.has_fringes
        GlassCard {
            VStack(alignment: .leading, spacing: Gap.LINE) {
                GlassCheckbox("All light", is_on: _all_light, is_mixed: has_some && !has_all)
                VStack(alignment: .leading, spacing: Gap.LINE) {
                    GlassCheckbox("Lamp", is_on: $scene.is_lamp_on)
                    GlassCheckbox("Colored fringes", is_on: $scene.has_fringes)
                }
                .padding(.leading, Gap.GROUP)
            }
        }
    }

    private var _all_light: Binding<Bool> {
        Binding { scene.is_lamp_on && scene.has_fringes } set: { is_on in
            scene.is_lamp_on = is_on
            scene.has_fringes = is_on
        }
    }
}

struct RadioGroupExample: View {
    @Binding var zoom: Double

    var body: some View {
        GlassCard {
            GlassRadioGroup(
                "Size",
                items: [GlassItem("Small crystal", value: 0.6), GlassItem("Medium crystal", value: 0.85), GlassItem("Large crystal", value: 1.2)],
                selection: $zoom
            )
        }
    }
}

struct SelectExample: View {
    @Binding var turn: Double

    var body: some View {
        GlassSelect("Side of the crystal", items: SIDES, selection: $turn)
    }
}

struct ComboboxExample: View {
    @Binding var lamp: Lamp
    @State private var _city: String? = "Oslo"

    /// Height of the sun at noon on 21 December, in degrees.
    private static let _SUN_HEIGHTS = [
        "Cairo": 37.0, "London": 15, "Madrid": 26, "Oslo": 7, "Paris": 18, "Reykjavik": 2,
        "Rome": 25, "San Francisco": 29, "Seoul": 29, "Tokyo": 31, "Vancouver": 17,
    ]

    var body: some View {
        GlassCombobox("Choose a city", items: _cities, selection: $_city)
            .frame(maxWidth: 260)
            .onChange(of: _city, initial: true) { _set_lamp() }
    }

    private var _cities: [GlassItem<String>] {
        Self._SUN_HEIGHTS.keys.sorted().map { GlassItem($0, value: $0) }
    }

    private func _set_lamp() {
        guard let _city, let height = Self._SUN_HEIGHTS[_city] else { return }
        lamp = Lamp(side: 40, height: height)
    }
}
