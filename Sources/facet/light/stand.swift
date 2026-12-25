/// The crystal on its plinth, with all of its light. Lengths are parts of the crystal height, as measured in the photo.

import Foundation
import simd

/// Everything is measured from the top left corner of the room, in points. The wall is at z = 0.
struct Stand {
    /// The way that the light of the lamp goes.
    let sun: Vector
    let eye: Vector
    /// Middle of the crystal.
    let center: Vector
    /// Height of the crystal.
    let unit: Double
    /// For each facet of the crystal: the normal, and the offset.
    let planes: [SIMD4<Float>]
    /// The part of the room that the crystal covers.
    let box: CGRect
    let plinth: Plinth
    let wall_light: LightMesh
    let top_light: LightMesh
}

/// Refraction index of the glass. Window glass has 1.52. Lead crystal has 1.6 or more.
let GLASS_INDEX = 1.55

private let _CRYSTAL_SHARE = 0.42
private let _FOOT_LEVEL = 0.68
private let _CRYSTAL_DEPTH = 0.9
private let _LAMP_RANGE = 1.1
private let _LIMITS = Limits(max_path: 9, min_strength: 0.005)
/// The outline of the crystal is a little soft.
private let _BOX_MARGIN = 3.0
private let _EYE = Vector(-0.12, -1.59, 7)

func plan_stand(size: CGSize, scene: RoomScene) -> Stand {
    let unit = size.height * _CRYSTAL_SHARE * scene.zoom
    let foot = Vector(size.width * scene.place, size.height * _FOOT_LEVEL, unit * _CRYSTAL_DEPTH)
    let center = foot + UP * (unit / 2)
    let eye = Vector(foot.x + _EYE.x * unit, foot.y + _EYE.y * unit, _EYE.z * unit)
    let sun = _aim_sun(scene.lamp)
    let crystal = cut_crystal(height: unit, turn: scene.turn)
    let plinth = Plinth(foot: foot, unit: unit)
    let shards = trace_shards(crystal, sun: sun, optics: Optics(index: GLASS_INDEX, fire: scene.fire), limits: _LIMITS)
    // The plinth stops the light that goes down to it, so that light does not get to the wall.
    let free_shards = shards.filter { !plinth.stops($0, center: center) }
    let light = { (shards: [Shard], receiver: Receiver) -> LightMesh in
        build_mesh(shards.compactMap { land_shard($0, center: center, receiver: receiver, lamp_range: unit * _LAMP_RANGE) })
    }
    return Stand(
        sun: sun,
        eye: eye,
        center: center,
        unit: unit,
        planes: crystal.facets.map { SIMD4(SIMD3<Float>($0.plane.normal), Float($0.plane.offset)) },
        box: _wrap_solid(crystal, center: center, eye: eye),
        plinth: plinth,
        wall_light: light(free_shards, WALL),
        top_light: light(shards, plinth.top)
    )
}

/// The lamp is `side` degrees to the right and `height` degrees up. The light goes away from it.
private func _aim_sun(_ lamp: Lamp) -> Vector {
    let side = to_radians(lamp.side)
    let height = to_radians(lamp.height)
    return Vector(-sin(side) * cos(height), sin(height), -cos(side) * cos(height))
}

/// The part of the screen that a solid covers when the eye is near.
private func _wrap_solid(_ solid: Solid, center: Vector, eye: Vector) -> CGRect {
    let spots = solid.facets.flatMap(\.corners).map { project_point($0 + center, eye: eye) }
    let low = spots.reduce(Point(repeating: .infinity), simd_min)
    let high = spots.reduce(Point(repeating: -.infinity), simd_max)
    return CGRect(x: low.x, y: low.y, width: high.x - low.x, height: high.y - low.y).insetBy(dx: -_BOX_MARGIN, dy: -_BOX_MARGIN)
}

/// Where the eye sees a point of the room on the plane of the wall.
func project_point(_ point: Vector, eye: Vector) -> Point {
    let growth = eye.z / (eye.z - point.z)
    return Point(eye.x + (point.x - eye.x) * growth, eye.y + (point.y - eye.y) * growth)
}
