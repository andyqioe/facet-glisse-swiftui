/// Turns patches of light into triangles for the GPU.
///
/// Each patch gets three rings: an outer ring with no light, an edge ring with full light, and
/// a core ring where the bright rim ends. The GPU blends between the rings, so the edges stay
/// smooth at all sizes. The sun is not a point: an edge gets softer when the light goes farther.

import Foundation
import simd

/// The layout agrees with LightVertex in room.metal.
struct LightVertex {
    var red_point: SIMD2<Float>
    var blue_point: SIMD2<Float>
    var shift: SIMD2<Float>
    var cover: Float
    var strength: Float
    var rim: Float
}

struct LightMesh {
    var vertices: [LightVertex] = []
    var indexes: [UInt32] = []
}

private let _SUN_SIZE = 0.0048
private let _MIN_FEATHER = 0.4
/// Two color samples next to each other must blend, or the eye sees stripes.
private let _COLOR_BLEND = 0.62
private let _RIM_WIDTH = 2.2
/// Some edges of a real shard are brighter, because the polish rounds the facet edges.
private let _MAX_RIM = 0.9
private let _MAX_MITER = 3.0
/// Fringes stay thin, as in the photo. A patch with a wider spread, in points, becomes weak.
private let _MAX_FRINGE = 16.0
private let _MIN_SIZE = 1e-3
/// A cut facet is not fully flat, so one side of its patch is brighter.
private let _RAMP = 0.62

/// How far one ring is from the edge of the patch, and what the GPU must do there.
private struct _Ring {
    let shift: Double
    let cover: Float
}

private struct _Outline {
    let patch: Patch
    let miters: [Point]
    let rings: [_Ring]
    /// One value for each corner.
    let strengths: [Double]
}

func build_mesh(_ patches: [Patch]) -> LightMesh {
    var mesh = LightMesh()
    for outline in patches.compactMap(_describe_outline) {
        let start = UInt32(mesh.vertices.count)
        for ring in outline.rings { mesh.vertices += _place_ring(ring, outline: outline) }
        mesh.indexes += _list_triangles(corners: UInt32(outline.miters.count)).map { $0 + start }
    }
    return mesh
}

private func _describe_outline(_ patch: Patch) -> _Outline? {
    let middle = zip(patch.red, patch.blue).map { ($0 + $1) / 2 }
    let area = _measure_area(middle)
    guard abs(area) >= _MIN_SIZE else { return nil }
    let border = _measure_border(middle)
    let spread = zip(patch.red, patch.blue).map(simd_distance).max() ?? 0
    let feather = max(_MIN_FEATHER + patch.range * _SUN_SIZE, spread / Double(COLOR_COUNT) * _COLOR_BLEND)
    let room = abs(area) / border
    let inset = min(feather, room)
    let core = min(inset + _RIM_WIDTH + feather, room * 1.001)
    let spill = border * (feather - inset) / 2
    let calm = 1 / (1 + pow(spread / _MAX_FRINGE, 2))
    let strength = patch.strength * calm * (abs(area) / (abs(area) + spill))
    return _Outline(
        patch: patch,
        miters: _find_miters(middle, turn: area < 0 ? -1 : 1),
        rings: [_Ring(shift: feather, cover: 0), _Ring(shift: -inset, cover: 1), _Ring(shift: -core, cover: 2)],
        strengths: _ramp_light(middle, seed: patch.strength).map { $0 * strength }
    )
}

private func _place_ring(_ ring: _Ring, outline: _Outline) -> [LightVertex] {
    outline.miters.indices.map { corner in
        LightVertex(
            red_point: SIMD2<Float>(outline.patch.red[corner]),
            blue_point: SIMD2<Float>(outline.patch.blue[corner]),
            shift: SIMD2<Float>(outline.miters[corner] * ring.shift),
            cover: ring.cover,
            strength: Float(outline.strengths[corner]),
            rim: Float(_draw_noise(corner, seed: outline.patch.strength) * _MAX_RIM)
        )
    }
}

/// Two bands of quads between the rings, then a fan for the core.
private func _list_triangles(corners: UInt32) -> [UInt32] {
    let bands = (0..<corners).flatMap { corner -> [UInt32] in
        let next = (corner + 1) % corners
        let edge = [corner, next, corners + corner, corners + corner, next, corners + next]
        return edge + edge.map { $0 + corners }
    }
    let fan = (1..<(corners - 1)).flatMap { [0, $0, $0 + 1] }.map { $0 + 2 * corners }
    return bands + fan
}

/// Share of the light at each corner. The mean of a patch stays near 1.
private func _ramp_light(_ corners: [Point], seed: Double) -> [Double] {
    let angle = _draw_noise(corners.count, seed: seed) * 2 * .pi
    let heights = corners.map { $0.x * cos(angle) + $0.y * sin(angle) }
    let low = heights.min() ?? 0
    let reach = max((heights.max() ?? 0) - low, _MIN_SIZE)
    return heights.map { 1 - _RAMP / 2 + _RAMP * ($0 - low) / reach }
}

/// The same patch gets the same number from 0 to 1 each time.
private func _draw_noise(_ index: Int, seed: Double) -> Double {
    let noise = sin(Double(index) * 12.9898 + seed * 78.233) * 43758.5453
    return noise - floor(noise)
}

/// For each corner, the way out of the polygon. Its length keeps the edges parallel.
private func _find_miters(_ corners: [Point], turn: Double) -> [Point] {
    corners.indices.map { index in
        let before = corners[(index + corners.count - 1) % corners.count]
        let after = corners[(index + 1) % corners.count]
        let arrive = _find_normal(from: before, to: corners[index], turn: turn)
        let leave = _find_normal(from: corners[index], to: after, turn: turn)
        return (arrive + leave) / max(1 + simd_dot(arrive, leave), 2 / (_MAX_MITER * _MAX_MITER))
    }
}

/// Unit vector that points out of the polygon at one edge.
private func _find_normal(from start: Point, to end: Point, turn: Double) -> Point {
    let side = end - start
    return Point(side.y, -side.x) * (turn / max(simd_length(side), 1e-6))
}

private func _measure_area(_ corners: [Point]) -> Double {
    corners.indices.reduce(0) { sum, index in
        let next = corners[(index + 1) % corners.count]
        return sum + (corners[index].x * next.y - next.x * corners[index].y) / 2
    }
}

private func _measure_border(_ corners: [Point]) -> Double {
    corners.indices.reduce(0) { $0 + simd_distance(corners[$1], corners[($1 + 1) % corners.count]) }
}
