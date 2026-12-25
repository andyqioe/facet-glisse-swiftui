/// How one piece of glass looks, and the numbers that glass.metal gets for it.

import CoreGraphics
import simd

struct GlassLook: Equatable {
    var tint: Tint
    var radius: Double
    var corner: GlassCorner
    /// How much the edge bends the picture.
    var bend: Double
    /// How far red light and blue light go apart.
    var dispersion: Double
    /// Blur, in points.
    var frost: Double
    /// Share of the light that goes through.
    var gain: Double
    var shine: Double
    /// The light on the edge of a card goes around it. On a control, it is only at the top and at the bottom.
    var is_card: Bool
}

/// The layout agrees with GlassSetup in glass.metal.
struct GlassSetup {
    var tint: SIMD4<Float>
    var size: SIMD2<Float>
    var origin: SIMD2<Float>
    var scale: SIMD2<Float>
    var room_size: SIMD2<Float>
    var radius: Float
    var power: Float
    var depth: Float
    var bend: Float
    var split: Float
    var frost: Float
    var gain: Float
    var shine: Float
    var is_card: Float
    var density: Float
}

/// The bent edge is not wider than this, in points.
private let _MAX_DEPTH = 36.0
private let _DEPTH_SHARE = 0.3
private let _BEND_SHARE = 0.5
private let _SPLIT_SHARE = 0.2

extension GlassSetup {
    /// `size` is the size of the glass, and `place` is where the reader sees it in the room. All lengths are in points.
    init(look: GlassLook, size: CGSize, place: CGRect, room_size: CGSize, density: Double) {
        let shorter = min(size.width, size.height)
        let depth = min(shorter * _DEPTH_SHARE, _MAX_DEPTH)
        self.init(
            tint: look.tint.encoded,
            size: _pack_size(size),
            origin: SIMD2(Float(place.minX), Float(place.minY)),
            scale: SIMD2(Float(place.width / size.width), Float(place.height / size.height)),
            room_size: _pack_size(room_size),
            radius: Float(min(look.radius, shorter / 2)),
            power: Float(look.corner.power),
            depth: Float(depth),
            bend: Float(look.bend * depth * _BEND_SHARE),
            split: Float(look.dispersion * _SPLIT_SHARE),
            frost: Float(look.frost),
            gain: Float(look.gain),
            shine: Float(look.shine),
            is_card: look.is_card ? 1 : 0,
            density: Float(density)
        )
    }
}

private func _pack_size(_ size: CGSize) -> SIMD2<Float> {
    SIMD2(Float(size.width), Float(size.height))
}
