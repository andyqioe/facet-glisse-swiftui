/// A cut body: a convex solid that is the common space behind a list of planes.

import simd

/// Points with dot(normal, point) <= offset are inside.
struct Plane: Equatable {
    var normal: Vector
    var offset: Double

    init(point: Vector, normal: Vector) {
        self.normal = simd_normalize(normal)
        offset = simd_dot(self.normal, point)
    }

    /// Signed distance: negative inside, positive outside.
    func measure_gap(_ point: Vector) -> Double {
        simd_dot(normal, point) - offset
    }

    /// Moves a point along a direction until it is on the plane.
    func catch_point(_ point: Vector, direction: Vector) -> Vector {
        point - direction * (measure_gap(point) / simd_dot(direction, normal))
    }
}

struct Facet {
    let plane: Plane
    let corners: [Vector]
    /// Planes through the facet edges. A point of the facet is inside all of them.
    let edges: [Plane]
    let center: Vector
    let reach: Double
}

struct Solid {
    let facets: [Facet]
}

let MIN_CORNERS = 3
private let _MIN_EDGE = 1e-4

/// Keeps the part of a flat polygon that is inside a plane.
func clip_polygon(_ corners: [Vector], by plane: Plane) -> [Vector] {
    guard let last = corners.last, !_is_inside(corners, plane) else { return corners }
    var kept: [Vector] = []
    kept.reserveCapacity(corners.count + 1)
    var start = last
    var start_gap = plane.measure_gap(start)
    for end in corners {
        let end_gap = plane.measure_gap(end)
        if start_gap * end_gap < 0 { kept.append(start + (end - start) * (start_gap / (start_gap - end_gap))) }
        if end_gap <= 0 { kept.append(end) }
        start = end
        start_gap = end_gap
    }
    return kept
}

func build_solid(_ planes: [Plane]) -> Solid {
    let reach = 4 * (planes.map { abs($0.offset) }.max() ?? 0)
    return Solid(facets: planes.compactMap { _cut_facet($0, planes: planes, reach: reach) })
}

/// Most polygons that the tracer cuts are fully inside, so this test saves much time.
private func _is_inside(_ corners: [Vector], _ plane: Plane) -> Bool {
    for corner in corners where plane.measure_gap(corner) > 0 { return false }
    return true
}

private func _cut_facet(_ plane: Plane, planes: [Plane], reach: Double) -> Facet? {
    var corners = _spread_sheet(plane, reach: reach)
    for other in planes where other != plane { corners = clip_polygon(corners, by: other) }
    corners = _drop_twins(corners)
    guard corners.count >= MIN_CORNERS else { return nil }
    return _describe_facet(plane, corners: corners)
}

/// A large square on the plane. The other planes cut it to size.
private func _spread_sheet(_ plane: Plane, reach: Double) -> [Vector] {
    let guide = abs(plane.normal.z) < 0.9 ? Vector(0, 0, 1) : Vector(1, 0, 0)
    let across = simd_normalize(simd_cross(guide, plane.normal)) * reach
    let along = simd_cross(plane.normal, across)
    let middle = plane.normal * plane.offset
    return [middle - across - along, middle + across - along, middle + across + along, middle - across + along]
}

private func _drop_twins(_ corners: [Vector]) -> [Vector] {
    corners.indices
        .filter { simd_distance(corners[$0], corners[($0 + 1) % corners.count]) > _MIN_EDGE }
        .map { corners[$0] }
}

private func _describe_facet(_ plane: Plane, corners: [Vector]) -> Facet {
    let center = find_middle(corners)
    let edges = corners.indices.map { index in
        let side = corners[(index + 1) % corners.count] - corners[index]
        return Plane(point: corners[index], normal: simd_cross(side, plane.normal))
    }
    let reach = corners.map { simd_distance($0, center) }.max() ?? 0
    return Facet(plane: plane, corners: corners, edges: edges, center: center, reach: reach)
}
