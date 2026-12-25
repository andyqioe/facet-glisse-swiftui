/// Compares the exact shards with a second method: many single rays that go through the same solid.
/// The two methods share only the rules for one surface.

import Testing
import simd

@testable import facet

private let _SUN = simd_normalize(Vector(-0.62, 0.35, -0.7))
private let _OPTICS = Optics(index: 1.55, fire: 0)
private let _LIMITS = Limits(max_path: 7, min_strength: 0)
private let _RAY_COUNT = 20_000.0

@Suite struct BeamTests {
    @Test("The shards hold the same light as many rays", arguments: [0.0, 80, 236])
    func compare_shards(turn: Double) {
        let solid = cut_crystal(height: 200, turn: turn)
        let shards = trace_shards(solid, sun: _SUN, optics: _OPTICS, limits: _LIMITS)
        let exits = _shoot_rays(solid)
        let shard_light = shards.reduce(0) { $0 + _measure_light($1) }
        let ray_light = exits.reduce(0) { $0 + $1.energy }
        #expect(shard_light < _measure_flow(solid))
        #expect(abs(shard_light / ray_light - 1) < 0.015)

        let shard_way = shards.reduce(Vector.zero) { $0 + $1.red.direction * _measure_light($1) }
        let ray_way = exits.reduce(Vector.zero) { $0 + $1.direction * $1.energy }
        #expect(simd_distance(shard_way, ray_way) < 0.015 * _measure_flow(solid))
    }

    @Test("Each strong ray leaves inside a shard", arguments: [0.0, 80, 236])
    func follow_strong_rays(turn: Double) {
        let solid = cut_crystal(height: 200, turn: turn)
        let shards = trace_shards(solid, sun: _SUN, optics: _OPTICS, limits: _LIMITS)
        let strong = _shoot_rays(solid).filter { $0.energy > 0.2 * _measure_flow(solid) / _RAY_COUNT }.prefix(2000)
        let missed = strong.filter { exit in !shards.contains { _holds_exit($0, exit) } }
        #expect(strong.count == 2000)
        #expect(missed.count < 20)
    }

    @Test("Blue light bends more than red light")
    func compare_colors() {
        let optics = Optics(index: 1.55, fire: 0.04)
        let shards = trace_shards(cut_crystal(height: 200, turn: 80), sun: _SUN, optics: optics, limits: _LIMITS)
        #expect(shards.contains { simd_distance($0.red.direction, $0.blue.direction) > 1e-2 })
    }
}

/// A part of a ray that left the solid.
private struct _Exit {
    let point: Vector
    let direction: Vector
    let energy: Double
}

// MARK: - Rays

private func _shoot_rays(_ solid: Solid) -> [_Exit] {
    var dice = _Dice(state: 12345)
    var exits: [_Exit] = []
    let flow = _measure_flow(solid)
    for facet_id in solid.facets.indices {
        let share = _measure_flow(solid.facets[facet_id]) / flow
        let count = Int((share * _RAY_COUNT).rounded())
        for _ in 0..<count {
            let start = _pick_point(solid.facets[facet_id].corners, dice: &dice)
            exits += _follow_ray(solid, start: start, facet_id: facet_id, energy: flow * share / Double(count))
        }
    }
    return exits
}

/// Follows one ray from the lamp. Each time that it meets a facet, a part of it leaves.
private func _follow_ray(_ solid: Solid, start: Vector, facet_id: Int, energy: Double) -> [_Exit] {
    let normal = solid.facets[facet_id].plane.normal
    guard var direction = bend_ray(_SUN, normal: normal, ratio: 1 / _OPTICS.index) else { return [] }
    let cos_before = -simd_dot(_SUN, normal)
    var left = energy * (1 - find_reflectance(cos_before: cos_before, cos_after: -simd_dot(direction, normal), ratio: 1 / _OPTICS.index))
    var point = start
    var current = facet_id
    var exits: [_Exit] = []
    for _ in 2..._LIMITS.max_path {
        (point, current) = _hit_facet(solid, origin: point, direction: direction, skip: current)
        let way_out = solid.facets[current].plane.normal
        let share = _find_exit(direction, way_out: way_out)
        if let outside = share.direction { exits.append(_Exit(point: point, direction: outside, energy: left * share.light)) }
        left *= 1 - share.light
        direction = simd_reflect(direction, way_out)
    }
    return exits
}

/// The light that leaves through a facet, as a share of the light that comes to it.
private func _find_exit(_ direction: Vector, way_out: Vector) -> (direction: Vector?, light: Double) {
    guard let outside = bend_ray(direction, normal: -way_out, ratio: _OPTICS.index) else { return (nil, 0) }
    let kept = find_reflectance(cos_before: simd_dot(direction, way_out), cos_after: simd_dot(outside, way_out), ratio: _OPTICS.index)
    return (outside, 1 - kept)
}

/// The first facet in the way of a ray that is inside the solid.
private func _hit_facet(_ solid: Solid, origin: Vector, direction: Vector, skip: Int) -> (point: Vector, facet_id: Int) {
    var nearest = (range: Double.infinity, facet_id: skip)
    for (facet_id, facet) in solid.facets.enumerated() where facet_id != skip {
        let slope = simd_dot(direction, facet.plane.normal)
        let range = slope > 1e-9 ? -facet.plane.measure_gap(origin) / slope : .infinity
        if range < nearest.range { nearest = (range, facet_id) }
    }
    return (origin + direction * nearest.range, nearest.facet_id)
}

// MARK: - Measurements

/// The light that goes in, on each square point of the facets.
private func _measure_flow(_ solid: Solid) -> Double {
    solid.facets.reduce(0) { $0 + _measure_flow($1) }
}

private func _measure_flow(_ facet: Facet) -> Double {
    simd_length(_find_spread(facet.corners)) * max(-simd_dot(_SUN, facet.plane.normal), 0)
}

/// Strength is the light on one square point across the beam.
private func _measure_light(_ shard: Shard) -> Double {
    shard.strength * abs(simd_dot(shard.red.direction, _find_spread(shard.red.corners)))
}

/// A vector that is normal to the polygon. Its length is the area.
private func _find_spread(_ corners: [Vector]) -> Vector {
    _cut_triangles(corners).reduce(.zero) { $0 + simd_cross($1[1] - $1[0], $1[2] - $1[0]) } / 2
}

private func _cut_triangles(_ corners: [Vector]) -> [[Vector]] {
    (1..<corners.count - 1).map { [corners[0], corners[$0], corners[$0 + 1]] }
}

private func _holds_exit(_ shard: Shard, _ exit: _Exit) -> Bool {
    let corners = shard.red.corners
    guard simd_dot(shard.red.direction, exit.direction) > 1 - 1e-9 else { return false }
    let turn = _find_spread(corners)
    return corners.indices.allSatisfy { index in
        let next = corners[(index + 1) % corners.count]
        return simd_dot(simd_cross(next - corners[index], exit.point - corners[index]), turn) >= -1e-3 * simd_length(turn)
    }
}

// MARK: - Random points

/// A small source of random numbers. Each run gives the same numbers.
private struct _Dice {
    var state: UInt64

    /// A number from 0 to 1.
    mutating func roll() -> Double {
        state &+= 0x9e37_79b9_7f4a_7c15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xbf58_476d_1ce4_e5b9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94d0_49bb_1331_11eb
        return Double((mixed ^ (mixed >> 31)) >> 11) / Double(1 << 53)
    }
}

/// A random point on a facet: picks a triangle by its size, then a point in it.
private func _pick_point(_ corners: [Vector], dice: inout _Dice) -> Vector {
    let triangles = _cut_triangles(corners)
    let areas = triangles.map { simd_length(_find_spread($0)) }
    var ticket = dice.roll() * areas.reduce(0, +)
    let index = areas.firstIndex { area in
        ticket -= area
        return ticket <= 0
    }
    let triangle = triangles[index ?? 0]
    let root = dice.roll().squareRoot()
    let along = dice.roll()
    return triangle[0] * (1 - root) + triangle[1] * (root * (1 - along)) + triangle[2] * (root * along)
}
