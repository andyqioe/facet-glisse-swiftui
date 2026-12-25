/// The block of stone below the crystal: three faces that the eye can see.

import simd

let UP = Vector(0, -1, 0)

/// One corner of a face. The layout agrees with FaceVertex in room.metal.
struct FaceVertex {
    var corner: SIMD3<Float>
    var tone: SIMD3<Float>
    /// The position on the top, from 0 to 1. It is below 0 on the other faces.
    var place: SIMD2<Float>
}

struct Plinth {
    let top: Receiver
    let size: Double

    private static let _MIDDLE = Point(0.11, 1.03)
    private static let _HALF = 0.65
    private static let _YAW = to_radians(38)

    init(foot: Vector, unit: Double) {
        let across = Vector(cos(Self._YAW), 0, -sin(Self._YAW))
        let along = Vector(sin(Self._YAW), 0, cos(Self._YAW))
        let middle = Vector(foot.x + Self._MIDDLE.x * unit, foot.y, Self._MIDDLE.y * unit)
        let origin = middle - (across + along) * (Self._HALF * unit)
        top = Receiver(origin: origin, across: across, along: along, normal: UP)
        size = 2 * Self._HALF * unit
    }

    /// True when the light of the shard goes down to the top.
    func stops(_ shard: Shard, center: Vector) -> Bool {
        guard let patch = land_shard(shard, center: center, receiver: top, lamp_range: .infinity) else { return false }
        let middle = find_middle(patch.red)
        return _is_on_top(middle.x) && _is_on_top(middle.y)
    }

    /// Two triangles for each face. On the screen, the plinth goes down to `bottom`, the lower edge of the room.
    func build_faces(eye: Vector, bottom: Double) -> [FaceVertex] {
        let low = eye.y + (bottom - eye.y) * (eye.z - _place_corner(1, 1).z) / eye.z
        let front = _build_wall([_place_corner(0, 1), _place_corner(1, 1)], low: low, paint: .PLINTH_FRONT, dim: 0.62)
        let side = _build_wall([_place_corner(1, 0), _place_corner(1, 1)], low: low, paint: .PLINTH_SIDE, dim: 0.6)
        return _split_face(front) + _split_face(side) + _split_face(_build_lid())
    }

    private func _is_on_top(_ value: Double) -> Bool {
        value > 0 && value < size
    }

    private func _place_corner(_ across: Double, _ along: Double) -> Vector {
        top.origin + top.across * (across * size) + top.along * (along * size)
    }

    /// The far edge gets less light than the near edge.
    private func _build_lid() -> [FaceVertex] {
        let near = Tint.PLINTH_TOP.linear
        return [Point(0, 0), Point(1, 0), Point(1, 1), Point(0, 1)].map { spot in
            let corner = SIMD3<Float>(_place_corner(spot.x, spot.y))
            return FaceVertex(corner: corner, tone: spot.y > 0 ? near : near * 0.7, place: SIMD2<Float>(spot))
        }
    }

    /// A face that goes down from one edge of the top. Its lower edge is darker.
    private func _build_wall(_ edge: [Vector], low: Double, paint: Tint, dim: Float) -> [FaceVertex] {
        let feet = edge.reversed().map { Vector($0.x, low, $0.z) }
        return edge.map { FaceVertex(corner: SIMD3<Float>($0), tone: paint.linear, place: [-1, -1]) }
            + feet.map { FaceVertex(corner: SIMD3<Float>($0), tone: paint.linear * dim, place: [-1, -1]) }
    }
}

private func _split_face(_ corners: [FaceVertex]) -> [FaceVertex] {
    [0, 1, 2, 0, 2, 3].map { corners[$0] }
}
