/// The values that make the glass. They change all pages of the app.

import facet
import SwiftUI

struct GlassPage: View {
    @Binding var settings: GlassSettings

    var body: some View {
        PageLayout {
            _Lens().frame(minHeight: _Lens.SIZE)
        } card: {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Set the glass").text_style(.HEADING).accessibilityAddTraits(.isHeader)
                    Spacer()
                    GlassButton("Reset") { settings = GlassSettings() }
                }
                .padding(.bottom, 6)
                _draw_slider("Bend", value: $settings.bend, range: 0...6, step: 0.1)
                _draw_slider("Split of the colors", value: $settings.dispersion, range: 0...6, step: 0.1)
                _draw_slider("Frost", value: $settings.frost, range: 0...12, step: 0.5)
                _draw_slider("Light", value: $settings.gain, range: 0.3...0.8, step: 0.01)
                GlassSegmentedControl("Corners", items: _corners, selection: $settings.corner).padding(.top, Gap.TIGHT)
            }
        }
    }

    private func _draw_slider(_ label: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(label)
                Spacer()
                Text(value.wrappedValue, format: .number.precision(.fractionLength(0...2))).foregroundStyle(Tint.IVORY_SOFT)
            }
            GlassSlider(label, value: value, in: range, step: step)
        }
        .padding(.top, 6)
    }

    private var _corners: [GlassItem<GlassCorner>] {
        [GlassItem("Round", value: .ROUND), GlassItem("Squircle", value: .SQUIRCLE), GlassItem("Cut", value: .CUT)]
    }
}

/// A round piece of clear glass that the reader can move.
private struct _Lens: View {
    @State private var _place = CGSize.zero
    @GestureState private var _drag = CGSize.zero

    static let SIZE = 148.0

    var body: some View {
        GeometryReader { space in
            GlassCard(.CLEAR, padding: 0, radius: Self.SIZE / 2) {
                Color.clear.frame(width: Self.SIZE, height: Self.SIZE)
            }
            .offset(_keep_inside(_place + _drag, space: space.size))
            .gesture(_move(in: space.size))
            .position(x: space.size.width / 2, y: space.size.height / 2)
            .accessibilityElement()
            .accessibilityLabel("Lens")
        }
    }

    private func _move(in space: CGSize) -> some Gesture {
        DragGesture()
            .updating($_drag) { drag, shift, _ in shift = drag.translation }
            .onEnded { _place = _keep_inside(_place + $0.translation, space: space) }
    }

    private func _keep_inside(_ place: CGSize, space: CGSize) -> CGSize {
        let limit = CGSize(width: max(space.width - Self.SIZE, 0) / 2, height: max(space.height - Self.SIZE, 0) / 2)
        return CGSize(
            width: min(max(place.width, -limit.width), limit.width),
            height: min(max(place.height, -limit.height), limit.height)
        )
    }
}

private func + (first: CGSize, second: CGSize) -> CGSize {
    CGSize(width: first.width + second.width, height: first.height + second.height)
}
