/// Where a beam lands: on the wall, or on the top of the plinth.

import simd

/// A flat surface with its own 2D axes.
struct Receiver {
    let origin: Vector
    let across: Vector
    let along: Vector
    let normal: Vector

    /// The position of a point of space on the two axes.
    func locate(_ point: Vector) -> Point {
        let offset = point - origin
        return Point(simd_dot(offset, across), simd_dot(offset, along))
    }

    /// The distance that the light goes before it lands.
    func measure_range(from corner: Vector, direction: Vector) -> Double {
        let height = simd_dot(corner - origin, normal)
        return min(height / -simd_dot(direction, normal), _MAX_RANGE)
    }
}

/// One polygon of light on a receiver.
struct Patch {
    let red: [Point]
    let blue: [Point]
    let range: Double
    let strength: Double
}

private let _MAX_RANGE = 6000.0
/// Light that goes along the receiver does not land.
private let _MIN_FACING = 1e-3

let WALL = Receiver(origin: .zero, across: Vector(1, 0, 0), along: Vector(0, 1, 0), normal: Vector(0, 0, 1))

/// `center` is the position of the body that the shard comes from.
/// `lamp_range` is the distance to the lamp. A near lamp makes the patches larger.
func land_shard(_ shard: Shard, center: Vector, receiver: Receiver, lamp_range: Double) -> Patch? {
    guard let red = _land_beam(shard.red, center: center, receiver: receiver) else { return nil }
    guard let blue = _land_beam(shard.blue, center: center, receiver: receiver) else { return nil }
    let facing = -simd_dot(shard.red.direction, receiver.normal)
    let range = receiver.measure_range(from: find_middle(shard.red.corners) + center, direction: shard.red.direction)
    let growth = 1 + range / lamp_range
    let strength = shard.strength * facing / (growth * growth)
    return Patch(red: _grow_patch(red, by: growth), blue: _grow_patch(blue, by: growth), range: range, strength: strength)
}

private func _grow_patch(_ corners: [Point], by growth: Double) -> [Point] {
    let middle = find_middle(corners)
    return corners.map { middle + ($0 - middle) * growth }
}

private func _land_beam(_ beam: Beam, center: Vector, receiver: Receiver) -> [Point]? {
    let facing = -simd_dot(beam.direction, receiver.normal)
    guard facing >= _MIN_FACING else { return nil }
    return beam.corners.map { corner in
        let start = corner + center
        return receiver.locate(start + beam.direction * receiver.measure_range(from: start, direction: beam.direction))
    }
}
