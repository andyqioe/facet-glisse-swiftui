/// Vectors come from simd. x goes right, y goes down, and z goes from the wall to the reader.

import simd

typealias Vector = SIMD3<Double>
typealias Point = SIMD2<Double>

/// Bends a direction at a surface (Snell's law).
/// The normal must point against the direction. `ratio` is the index before / the index after.
/// Returns nil when all of the light stays inside (total internal reflection).
func bend_ray(_ direction: Vector, normal: Vector, ratio: Double) -> Vector? {
    let bent = simd_refract(direction, normal, ratio)
    return bent == .zero ? nil : bent
}

/// Part of the light that a clear surface reflects (Fresnel, mean of the two polarizations).
func find_reflectance(cos_before: Double, cos_after: Double, ratio: Double) -> Double {
    let parallel = (cos_before - ratio * cos_after) / (cos_before + ratio * cos_after)
    let crossed = (ratio * cos_before - cos_after) / (ratio * cos_before + cos_after)
    return (parallel * parallel + crossed * crossed) / 2
}

/// Turns a vector around the vertical axis. `angle` is in degrees.
func turn_vector(_ source: Vector, angle: Double) -> Vector {
    let cosine = cos(to_radians(angle))
    let sine = sin(to_radians(angle))
    return Vector(source.x * cosine + source.z * sine, source.y, source.z * cosine - source.x * sine)
}

func to_radians(_ degrees: Double) -> Double {
    degrees * .pi / 180
}

/// The mean of a list of points.
func find_middle<Spot: SIMD>(_ spots: [Spot]) -> Spot where Spot.Scalar == Double {
    var sum = Spot.zero
    for spot in spots { sum += spot }
    return sum / Double(spots.count)
}
