/// Examines how a beam lands, and the light of its mesh.

import Testing
import simd

@testable import facet

private let _SQUARE = [Vector(-20, -20, 0), Vector(20, -20, 0), Vector(20, 20, 0), Vector(-20, 20, 0)]

@Suite struct LightTests {
    @Test("A straight beam lands at the same place")
    func land_straight_beam() throws {
        let patch = try _land_square(center: Vector(100, 50, 30))
        #expect(patch.red[0] == Point(80, 30))
        #expect(patch.range == 30)
        #expect(patch.strength == 0.8)
    }

    @Test("A beam with a slope lands to the side")
    func land_sloped_beam() throws {
        let patch = try _land_square(direction: simd_normalize(Vector(-1, 0, -1)), center: Vector(0, 0, 30))
        #expect(abs(patch.red[0].x + 50) < 1e-9)
        #expect(abs(patch.strength - 0.8 * 0.5.squareRoot()) < 1e-9)
    }

    @Test("A beam that goes away makes no patch")
    func miss_receiver() {
        let shard = _make_shard(direction: Vector(0, 0, 1))
        #expect(land_shard(shard, center: Vector(0, 0, 30), receiver: WALL, lamp_range: .infinity) == nil)
    }

    @Test("A near lamp keeps the total light")
    func spread_light() throws {
        let patch = try _land_square(center: Vector(0, 0, 300), lamp_range: 300)
        let width = patch.red[1].x - patch.red[0].x
        #expect(width == 80)
        #expect(abs(patch.strength * width * width - 0.8 * 1600) < 1e-6)
    }

    @Test("The mesh holds the light of its patch")
    func add_mesh_light() throws {
        let mesh = build_mesh([try _land_square(center: Vector(0, 0, 30))])
        let total = stride(from: 0, to: mesh.indexes.count, by: 3).reduce(0.0) { sum, start in
            sum + _measure_light(mesh.indexes[start..<start + 3].map { mesh.vertices[Int($0)] })
        }
        #expect(abs(total / (0.8 * 1600) - 1) < 0.03)
    }

    @Test("All colors together make white light")
    func add_colors() {
        let sum = split_white().reduce(SIMD4<Float>.zero, +)
        #expect(split_white().count == COLOR_COUNT)
        #expect(simd_distance(sum, SIMD4(1, 1, 1, 0)) < 1e-6)
    }
}

private func _make_shard(direction: Vector) -> Shard {
    let beam = Beam(corners: _SQUARE, direction: direction)
    return Shard(red: beam, blue: beam, strength: 0.8)
}

private func _land_square(direction: Vector = Vector(0, 0, -1), center: Vector, lamp_range: Double = .infinity) throws -> Patch {
    try #require(land_shard(_make_shard(direction: direction), center: center, receiver: WALL, lamp_range: lamp_range))
}

/// The light on one triangle: its area, times the mean light of its corners.
private func _measure_light(_ corners: [LightVertex]) -> Double {
    let spots = corners.map { $0.red_point + $0.shift }
    let sides = (spots[1] - spots[0], spots[2] - spots[0])
    let area = abs(sides.0.x * sides.1.y - sides.0.y * sides.1.x) / 2
    let light = corners.reduce(Float.zero) { $0 + min($1.cover, 1) * $1.strength } / 3
    return Double(area * light)
}
