/// The show piece: an irregular standing crystal, measured from a photo.

import simd

/// One facet: the way it faces, and one point on it. Sizes are parts of the crystal height.
private struct _Setting {
    let facing: Vector
    let point: Vector

    init(_ facing: Vector, _ point: Vector) {
        self.facing = facing
        self.point = point
    }
}

private let _HEART = Vector(-0.01, -0.11, 0.27)
private let _HIP = Vector(-0.1, 0.217, 0.17)
private let _RIB = Vector(0.228, -0.028, 0.213)
private let _TIP = Vector(-0.08, -0.5, -0.08)

private let _SETTINGS: [_Setting] = [
    // front
    _Setting(Vector(0.25, -0.05, 0.97), _HEART),
    _Setting(Vector(-0.45, -0.55, 0.7), _HEART),
    _Setting(Vector(-0.8, -0.1, 0.59), _HEART),
    _Setting(Vector(-0.55, 0.1, 0.83), _HEART),
    _Setting(Vector(-0.72, 0.42, 0.55), _HIP),
    _Setting(Vector(0.7, -0.5, 0.51), _RIB),
    _Setting(Vector(0.93, 0.08, 0.36), _RIB),
    _Setting(Vector(0.35, 0.5, 0.79), Vector(0.08, 0.46, 0.25)),
    // back
    _Setting(Vector(-0.4, -0.35, -0.85), Vector(0, 0, -0.318)),
    _Setting(Vector(0.55, -0.15, -0.82), Vector(0, 0, -0.32)),
    _Setting(Vector(-0.85, 0.2, -0.48), Vector(-0.307, 0.09, -0.1)),
    _Setting(Vector(0.15, 0.4, -0.9), Vector(0, 0, -0.366)),
    _Setting(Vector(0.8, 0.3, -0.52), Vector(0.25, 0.44, 0)),
    _Setting(Vector(0.1, -0.7, -0.7), Vector(0, -0.35, -0.22)),
    // foot: small facets that put rays of light on the plinth
    _Setting(Vector(-0.71, 0.01, 0.71), Vector(-0.118, 0.43, 0.148)),
    _Setting(Vector(-0.51, 0.29, -0.81), Vector(-0.103, 0.445, -0.209)),
    _Setting(Vector(-0.89, 0.07, -0.45), Vector(-0.253, 0.278, -0.142)),
    _Setting(Vector(0.75, 0.57, -0.33), Vector(0.301, 0.264, -0.119)),
    _Setting(Vector(-0.89, 0.15, -0.43), Vector(-0.212, 0.486, -0.119)),
    _Setting(Vector(-0.2, 0.53, -0.82), Vector(-0.043, 0.264, -0.3)),
    _Setting(Vector(0.86, 0.23, -0.45), Vector(0.217, 0.425, -0.097)),
    // tip and base
    _Setting(Vector(0.15, -0.97, 0.2), _TIP),
    _Setting(Vector(0, 1, 0), Vector(0, 0.5, 0)),
]

/// `turn` rotates the crystal on its stand, in degrees.
func cut_crystal(height: Double, turn: Double) -> Solid {
    build_solid(_SETTINGS.map { setting in
        Plane(point: turn_vector(setting.point * height, angle: turn), normal: turn_vector(setting.facing, angle: turn))
    })
}
