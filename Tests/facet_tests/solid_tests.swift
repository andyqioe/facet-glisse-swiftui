/// Examines the solids: a cube, and the cut crystal.

import Testing
import simd

@testable import facet

@Suite struct SolidTests {
    @Test("A cube has six square facets")
    func build_cube() {
        let axes = [Vector(1, 0, 0), Vector(0, 1, 0), Vector(0, 0, 1)]
        let cube = build_solid(axes.flatMap { [$0, -$0] }.map { Plane(point: $0 * 5, normal: $0) })
        #expect(cube.facets.map(\.corners.count) == [4, 4, 4, 4, 4, 4])
        #expect(_is_closed(cube))
    }

    @Test("A cut keeps only the part inside")
    func cut_square() {
        let square = [Vector(0, 0, 0), Vector(4, 0, 0), Vector(4, 4, 0), Vector(0, 4, 0)]
        let half = clip_polygon(square, by: Plane(point: Vector(1, 0, 0), normal: Vector(1, 0, 0)))
        #expect(half.count == 4)
        #expect(half.map(\.x).max() == 1)
        #expect(clip_polygon(square, by: Plane(point: Vector(-1, 0, 0), normal: Vector(1, 0, 0))).isEmpty)
    }

    @Test("The crystal is a closed solid", arguments: [0.0, 80, 236])
    func close_crystal(turn: Double) throws {
        let crystal = cut_crystal(height: 300, turn: turn)
        let corners = crystal.facets.flatMap(\.corners)
        let gaps = crystal.facets.flatMap { facet in corners.map(facet.plane.measure_gap) }
        #expect(crystal.facets.count == 23)
        #expect(_is_closed(crystal))
        #expect(try #require(gaps.max()) < 1e-6)
    }
}

/// Euler: corners - edges + facets = 2 for each closed convex solid.
private func _is_closed(_ solid: Solid) -> Bool {
    let spots = solid.facets.flatMap(\.corners)
    let corners = spots.reduce(into: [Vector]()) { known, spot in
        let is_known = known.contains { simd_distance($0, spot) < 1e-3 }
        if !is_known { known.append(spot) }
    }
    return corners.count - spots.count / 2 + solid.facets.count == 2
}
