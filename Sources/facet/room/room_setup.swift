/// The numbers that the shaders of room.metal get. Each layout agrees with the type of the same name there.

import Foundation
import simd

struct LightSetup {
    var receiver_size: SIMD2<Float>
    var color_count = Float(COLOR_COUNT)
}

struct RoomSetup {
    var box: SIMD4<Float>
    var wall_cool = Tint.WALL_COOL.linear
    var wall_warm = Tint.WALL_WARM.linear
    var wall_lit = Tint.WALL_LIT.linear
    var sun: SIMD3<Float>
    var eye: SIMD3<Float>
    var center: SIMD3<Float>
    var room_size: SIMD2<Float>
    var unit: Float
    var shelf_level: Float
    var power: Float
    var exposure: Float
    var density: Float
    var glass_index = Float(GLASS_INDEX)
    var fire: Float
    var plane_count: Int32
}

/// The number of facets that room.metal has room for.
let MAX_PLANES = 32
private let _EXPOSURE = 3.74
/// The eye is near the crystal, so the colors there have less room to go apart than on the wall.
private let _EYE_FIRE = 0.35

extension RoomSetup {
    /// `size` is the size of the room in points. `density` is the number of pixels for each point.
    init(stand: Stand, scene: RoomScene, size: CGSize, density: Double) {
        self.init(
            box: SIMD4(Float(stand.box.minX), Float(stand.box.minY), Float(stand.box.maxX), Float(stand.box.maxY)),
            sun: SIMD3<Float>(stand.sun),
            eye: SIMD3<Float>(stand.eye),
            center: SIMD3<Float>(stand.center),
            room_size: SIMD2(Float(size.width), Float(size.height)),
            unit: Float(stand.unit),
            shelf_level: Float(stand.plinth.top.origin.y),
            power: Float(scene.power),
            exposure: Float(_EXPOSURE * scene.power),
            density: Float(density),
            fire: Float(scene.fire * _EYE_FIRE),
            plane_count: Int32(stand.planes.count)
        )
    }
}

/// A shader gets its numbers first, and then its list. The list has room for `count` rows.
func pack_setup<Setup>(_ setup: Setup, rows: [SIMD4<Float>] = [], count: Int = 0) -> Data {
    let list_start = MemoryLayout<Setup>.stride
    var bytes = withUnsafeBytes(of: setup) { Data($0) }
    bytes.append(Data(count: list_start - bytes.count))
    rows.prefix(count).withUnsafeBytes { bytes.append(contentsOf: $0) }
    bytes.append(Data(count: list_start + count * MemoryLayout<SIMD4<Float>>.stride - bytes.count))
    return bytes
}
