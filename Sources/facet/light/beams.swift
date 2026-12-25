/// Follows sunlight through a cut body.
///
/// Sunlight is parallel and each facet is flat. Thus the light that takes one path through
/// the facets leaves as one flat-sided beam, and it makes one sharp polygon on a wall.
/// The tracer finds these beams exactly. It does not use random samples.

import simd

struct Optics {
    /// Refraction index for the middle of the spectrum.
    let index: Double
    /// Difference in the index between red light and blue light.
    let fire: Double
}

/// Where the tracer stops.
struct Limits {
    let max_path: Int
    let min_strength: Double
}

/// One beam that left the body. `red` and `blue` are the two ends of its spectrum.
struct Shard {
    let red: Beam
    let blue: Beam
    let strength: Double
}

/// Parallel light: the corners of the beam on the last facet, and where it goes.
struct Beam {
    let corners: [Vector]
    let direction: Vector
}

func trace_shards(_ solid: Solid, sun: Vector, optics: Optics, limits: Limits) -> [Shard] {
    var tracer = _Tracer(solid: solid, sun: sun, optics: optics, limits: limits)
    return tracer.trace()
}

private struct _InnerBeam {
    var corners: [Vector]
    var direction: Vector
    var strength: Double
    /// The numbers of the facets that the light met.
    var path: [Int]
}

private let _MIN_AREA = 0.25
private let _MIN_SLOPE = 1e-6

private struct _Tracer {
    let solid: Solid
    let sun: Vector
    let optics: Optics
    let limits: Limits
    var shards: [Shard] = []
    var waiting: [_InnerBeam] = []

    init(solid: Solid, sun: Vector, optics: Optics, limits: Limits) {
        self.solid = solid
        self.sun = sun
        self.optics = optics
        self.limits = limits
    }

    mutating func trace() -> [Shard] {
        waiting = solid.facets.indices.compactMap(_enter_facet)
        while let beam = waiting.popLast() {
            for part in _split_beam(beam) { _meet_facet(part) }
        }
        return shards
    }

    private func _enter_facet(_ facet_id: Int) -> _InnerBeam? {
        let facet = solid.facets[facet_id]
        let normal = facet.plane.normal
        let cos_before = -simd_dot(sun, normal)
        guard cos_before > 0, let direction = bend_ray(sun, normal: normal, ratio: 1 / optics.index) else { return nil }
        let cos_after = -simd_dot(direction, normal)
        let passed = 1 - find_reflectance(cos_before: cos_before, cos_after: cos_after, ratio: 1 / optics.index)
        return _InnerBeam(corners: facet.corners, direction: direction, strength: passed * cos_before / cos_after, path: [facet_id])
    }

    /// Divides a beam between the facets that it hits.
    private func _split_beam(_ beam: _InnerBeam) -> [_InnerBeam] {
        let center = find_middle(beam.corners)
        let reach = beam.corners.map { simd_distance($0, center) }.max() ?? 0
        return solid.facets.indices.compactMap { facet_id in
            let facet = solid.facets[facet_id]
            guard _can_reach(facet, direction: beam.direction, center: center, reach: reach) else { return nil }
            let corners = _cast_beam(beam, onto: facet)
            guard corners.count >= MIN_CORNERS else { return nil }
            return _InnerBeam(corners: corners, direction: beam.direction, strength: beam.strength, path: beam.path + [facet_id])
        }
    }

    /// At a facet, one part of the light goes out and one part stays in.
    private mutating func _meet_facet(_ beam: _InnerBeam) {
        let normal = solid.facets[beam.path[beam.path.count - 1]].plane.normal
        let kept = _release_light(beam, normal: normal)
        let strength_in = beam.strength * kept
        let is_done = strength_in < limits.min_strength || beam.path.count >= limits.max_path
        if is_done { return }
        let mirrored = simd_reflect(beam.direction, normal)
        waiting.append(_InnerBeam(corners: beam.corners, direction: mirrored, strength: strength_in, path: beam.path))
    }

    /// Lets light out through a facet. Returns the share that stays inside.
    private mutating func _release_light(_ beam: _InnerBeam, normal: Vector) -> Double {
        guard let outside = bend_ray(beam.direction, normal: -normal, ratio: optics.index) else { return 1 }
        let cos_before = simd_dot(beam.direction, normal)
        let cos_after = simd_dot(outside, normal)
        let kept = find_reflectance(cos_before: cos_before, cos_after: cos_after, ratio: optics.index)
        let strength = beam.strength * (1 - kept) * cos_before / cos_after
        let shard = strength > limits.min_strength ? _spread_colors(beam, strength: strength) : nil
        if let shard { shards.append(shard) }
        return kept
    }

    /// Follows the same path again with the red index and with the blue index.
    private func _spread_colors(_ beam: _InnerBeam, strength: Double) -> Shard? {
        let planes = beam.path.map { solid.facets[$0].plane }
        guard let middle = _find_route(planes, index: optics.index) else { return nil }
        let starts = beam.corners.map { _rewind_point($0, planes: planes, route: middle) }
        let ends = [-optics.fire / 2, optics.fire / 2].map { change in
            let route = _find_route(planes, index: optics.index + change) ?? middle
            let corners = starts.map { _replay_point($0, planes: planes, route: route) }
            return Beam(corners: corners, direction: route[route.count - 1])
        }
        return Shard(red: ends[0], blue: ends[1], strength: strength)
    }

    /// The direction after each facet of a path. Returns nil when this color cannot leave.
    private func _find_route(_ planes: [Plane], index: Double) -> [Vector]? {
        guard var direction = bend_ray(sun, normal: planes[0].normal, ratio: 1 / index) else { return nil }
        var route = [direction]
        for plane in planes.dropFirst().dropLast() {
            direction = simd_reflect(direction, plane.normal)
            route.append(direction)
        }
        guard let outside = bend_ray(direction, normal: -planes[planes.count - 1].normal, ratio: index) else { return nil }
        return route + [outside]
    }
}

private func _can_reach(_ facet: Facet, direction: Vector, center: Vector, reach: Double) -> Bool {
    let slope = simd_dot(direction, facet.plane.normal)
    guard slope >= _MIN_SLOPE else { return false }
    let landing = facet.plane.catch_point(center, direction: direction)
    return simd_distance(landing, facet.center) < facet.reach + reach / slope
}

private func _cast_beam(_ beam: _InnerBeam, onto facet: Facet) -> [Vector] {
    var corners = beam.corners.map { facet.plane.catch_point($0, direction: beam.direction) }
    for edge in facet.edges {
        corners = clip_polygon(corners, by: edge)
        if corners.count < MIN_CORNERS { return [] }
    }
    return _measure_area(corners) > _MIN_AREA ? corners : []
}

private func _rewind_point(_ point: Vector, planes: [Plane], route: [Vector]) -> Vector {
    var current = point
    for step in planes.indices.dropLast().reversed() { current = planes[step].catch_point(current, direction: route[step]) }
    return current
}

private func _replay_point(_ point: Vector, planes: [Plane], route: [Vector]) -> Vector {
    var current = point
    for step in planes.indices.dropFirst() { current = planes[step].catch_point(current, direction: route[step - 1]) }
    return current
}

/// Area of a flat polygon in space.
private func _measure_area(_ corners: [Vector]) -> Double {
    var sum = Vector.zero
    for index in 1..<(corners.count - 1) {
        sum += simd_cross(corners[index] - corners[0], corners[index + 1] - corners[0])
    }
    return simd_length(sum) / 2
}
