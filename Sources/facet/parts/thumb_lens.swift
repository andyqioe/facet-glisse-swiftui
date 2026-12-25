/// The thumb of a switch, a slider or a row of items. While the reader holds it, it is a lens of clear glass.

import SwiftUI

/// Draws a control for each step of its thumb. The thumb goes to a new place with a spring, but a finger moves it at once.
struct ThumbTrack<Content: View>: View {
    let position: Double
    /// nil at rest.
    let hold: Hold?
    /// Gets the position and the lift. The lift is 0 at rest, and 1 while the reader holds the thumb.
    @ViewBuilder let content: (Double, Double) -> Content

    var body: some View {
        _ThumbStep(value: position) { position in
            _ThumbStep(value: hold == nil ? 0 : 1) { lift in content(position, min(max(lift, 0), 1)) }
                .thumb_spring(hold == nil)
        }
        .thumb_spring(position, is_off: hold?.is_drag ?? false)
    }
}

/// One step on the way to a new value. All pieces of the control get the same value, thus they agree in each picture.
private struct _ThumbStep<Content: View>: View, Animatable {
    var value: Double
    let content: (Double) -> Content

    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        content(value)
    }
}

/// Bends what the control draws below the thumb.
struct ThumbLens: ViewModifier {
    /// The place of the thumb at rest.
    let frame: CGRect
    /// The lens is larger than the thumb at rest by this size.
    let growth: CGSize
    let lift: Double
    /// False when the control draws the face of the thumb itself.
    var has_face = true
    @Environment(\.glass_settings) private var _settings

    private static let _BEND = 7.0
    private static let _SPLIT = 0.3
    /// A lens becomes too weak to see below this value.
    private static let _MIN_LIFT = 0.01

    func body(content: Content) -> some View {
        let lens = frame.insetBy(dx: -growth.width / 2 * lift, dy: -growth.height / 2 * lift)
        content
            .layerEffect(
                SHADERS.bend_layer(
                    .float4(lens.minX, lens.minY, lens.width, lens.height),
                    .float(_settings.corner.power),
                    .float(Self._BEND),
                    .float(Self._SPLIT),
                    .float(lift)
                ),
                maxSampleOffset: CGSize(width: Self._BEND * 2, height: Self._BEND * 2),
                isEnabled: lift > Self._MIN_LIFT
            )
            .overlay(alignment: .topLeading) {
                ZStack {
                    _draw_rim(radius: lens.height / 2)
                    if has_face { _face }
                }
                .frame(width: lens.width, height: lens.height)
                .offset(x: lens.minX, y: lens.minY)
                .allowsHitTesting(false)
            }
    }

    private func _draw_rim(radius: Double) -> some View {
        Pane(kind: .CLEAR, radius: radius)
            .environment(\.is_on_glass, true)
            .opacity(lift)
    }

    /// The white part of the thumb. It goes away while the thumb is a lens.
    private var _face: some View {
        Plate()
            .foregroundStyle(Tint(0xffffff))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
            .opacity(1 - 0.88 * lift)
    }
}

/// All thumbs move with this spring. For a reader who asks for less motion, they move at once.
private struct _ThumbSpring<Value: Equatable>: ViewModifier {
    let value: Value
    let is_off: Bool
    @Environment(\.accessibilityReduceMotion) private var _is_still

    func body(content: Content) -> some View {
        content.animation(is_off || _is_still ? nil : .interpolatingSpring(stiffness: 1000, damping: 60), value: value)
    }
}

extension View {
    func thumb_spring(_ value: some Equatable, is_off: Bool = false) -> some View {
        modifier(_ThumbSpring(value: value, is_off: is_off))
    }
}
