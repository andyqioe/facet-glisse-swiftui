/// Draws rooms and glass with Metal. All rooms and all glass of an app share one renderer.

import CoreGraphics
import Foundation
import Metal
import OSLog

/// One picture of a room. `size` is in points, and `density` is the number of pixels for each point.
struct RoomFrame {
    let size: CGSize
    let density: Double
    let scene: RoomScene
    let stand: Stand
}

/// The pictures that the passes hand on.
struct RoomTargets {
    /// One texel for each point. Its numbers can be larger than 1, because many shards can land on one place.
    let light_map: any MTLTexture
    /// The room as light, in device pixels.
    let picture: any MTLTexture
    /// A copy for the crystal. A shader cannot read the picture that it draws into.
    let backdrop: any MTLTexture
    /// What the reader sees. The glass reads its smaller copies for the frost.
    let screen: any MTLTexture
}

private enum _Pass: CaseIterable {
    case LIGHT, WALL, PLINTH, CRYSTAL, SCREEN, GLASS
}

private enum _Blend {
    case REPLACE, ADD, LAY_OVER
}

private struct _Recipe {
    let vertex: String
    let fragment: String
    let format: MTLPixelFormat
    var blend = _Blend.REPLACE
}

private enum _DrawError: Error {
    case NO_DEVICE, NO_TEXTURE, NO_RECIPE(_Pass)
}

/// Light needs numbers above 1.
private let _LIGHT_FORMAT = MTLPixelFormat.rgba16Float
private let _PICTURE_FORMAT = MTLPixelFormat.rgba8Unorm_srgb
private let _RECIPES: [_Pass: _Recipe] = [
    .LIGHT: _Recipe(vertex: "light_vertex", fragment: "light_fragment", format: _LIGHT_FORMAT, blend: .ADD),
    .WALL: _Recipe(vertex: "fill_vertex", fragment: "wall_fragment", format: _PICTURE_FORMAT),
    .PLINTH: _Recipe(vertex: "plinth_vertex", fragment: "plinth_fragment", format: _PICTURE_FORMAT),
    .CRYSTAL: _Recipe(vertex: "crystal_vertex", fragment: "crystal_fragment", format: _PICTURE_FORMAT, blend: .LAY_OVER),
    .SCREEN: _Recipe(vertex: "fill_vertex", fragment: "screen_fragment", format: Renderer.SCREEN_FORMAT),
    .GLASS: _Recipe(vertex: "glass_vertex", fragment: "glass_fragment", format: Renderer.SCREEN_FORMAT),
]
private let _TOP_TEXELS = 768
/// Each light map has smaller and smaller copies. The small ones make the soft glow.
private let _GLOW_LEVELS = 7
/// The crystal bends the view. Thus it needs the picture around it, not only the picture behind it.
private let _COPY_MARGIN = 0.5

@MainActor
final class Renderer {
    /// nil when the device cannot use Metal.
    static let shared = _open_renderer()
    nonisolated static let SCREEN_FORMAT = MTLPixelFormat.bgra8Unorm

    let device: any MTLDevice
    private let _queue: any MTLCommandQueue
    private let _pipelines: [_Pass: any MTLRenderPipelineState]
    private let _paint: any MTLTexture
    private let _top_light: any MTLTexture
    private let _tints = split_white()

    init() throws {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else {
            throw _DrawError.NO_DEVICE
        }
        let library = try device.makeDefaultLibrary(bundle: .module)
        self.device = device
        _queue = queue
        _pipelines = try Dictionary(uniqueKeysWithValues: _Pass.allCases.map { pass in
            (pass, try _build_pipeline(pass, library: library))
        })
        _paint = try _create_paint(device)
        _top_light = try _create_target(device, _LIGHT_FORMAT, width: _TOP_TEXELS, height: _TOP_TEXELS, levels: _GLOW_LEVELS)
    }

    func start_commands() -> (any MTLCommandBuffer)? {
        _queue.makeCommandBuffer()
    }

    func create_targets(size: CGSize, density: Double) throws -> RoomTargets {
        let width = max(Int((size.width * density).rounded()), 1)
        let height = max(Int((size.height * density).rounded()), 1)
        let points = (width: Int(size.width.rounded(.up)), height: Int(size.height.rounded(.up)))
        return RoomTargets(
            light_map: try _create_target(device, _LIGHT_FORMAT, width: points.width, height: points.height, levels: _GLOW_LEVELS),
            picture: try _create_target(device, _PICTURE_FORMAT, width: width, height: height),
            backdrop: try _create_target(device, _PICTURE_FORMAT, width: width, height: height),
            screen: try _create_target(device, Renderer.SCREEN_FORMAT, width: width, height: height, levels: _count_levels(width, height))
        )
    }

    /// Draws the light, the wall, the plinth and the crystal, and then the screen colors.
    func draw_room(_ frame: RoomFrame, into targets: RoomTargets, commands: any MTLCommandBuffer) {
        let setup = RoomSetup(stand: frame.stand, scene: frame.scene, size: frame.size, density: frame.density)
        let room = pack_setup(setup, rows: frame.stand.planes, count: MAX_PLANES)
        let top_size = CGSize(width: frame.stand.plinth.size, height: frame.stand.plinth.size)
        _draw_light(frame.stand.wall_light, size: frame.size, into: targets.light_map, commands: commands)
        _draw_light(frame.stand.top_light, size: top_size, into: _top_light, commands: commands)
        _fill_levels([targets.light_map, _top_light], commands: commands)
        _draw_picture(frame, room: room, targets: targets, commands: commands)
        _copy_picture(frame, targets: targets, commands: commands)
        _draw_crystal(room: room, targets: targets, commands: commands)
        _draw_screen(room: room, targets: targets, commands: commands)
        _fill_levels([targets.screen], commands: commands)
    }

    /// Draws one piece of glass. It fills the target.
    func draw_glass(_ setup: GlassSetup, screen: any MTLTexture, into target: any MTLTexture, commands: any MTLCommandBuffer) {
        guard let encoder = _open_pass(target, load: .dontCare, commands: commands) else { return }
        _use(.GLASS, setup: pack_setup(setup), on: encoder)
        encoder.setFragmentTexture(screen, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
    }

    func copy_texture(_ source: any MTLTexture, to target: any MTLTexture, commands: any MTLCommandBuffer) {
        let size = MTLSize(width: min(source.width, target.width), height: min(source.height, target.height), depth: 1)
        _copy_part(source, to: target, origin: MTLOrigin(), size: size, commands: commands)
    }

    // MARK: - Passes

    /// Adds all patches of light. The GPU draws each patch one time for each color sample.
    private func _draw_light(_ mesh: LightMesh, size: CGSize, into target: any MTLTexture, commands: any MTLCommandBuffer) {
        guard let encoder = _open_pass(target, load: .clear, commands: commands) else { return }
        defer { encoder.endEncoding() }
        guard let vertices = _load_list(mesh.vertices), let indexes = _load_list(mesh.indexes) else { return }
        let setup = LightSetup(receiver_size: SIMD2(Float(size.width), Float(size.height)))
        _use(.LIGHT, on: encoder)
        encoder.setVertexBuffer(vertices, offset: 0, index: 0)
        _send_setup(pack_setup(setup, rows: _tints, count: COLOR_COUNT), to: encoder.setVertexBytes, index: 1)
        encoder.drawIndexedPrimitives(
            type: .triangle,
            indexCount: mesh.indexes.count,
            indexType: .uint32,
            indexBuffer: indexes,
            indexBufferOffset: 0,
            instanceCount: COLOR_COUNT
        )
    }

    /// The wall, and the plinth in front of it.
    private func _draw_picture(_ frame: RoomFrame, room: Data, targets: RoomTargets, commands: any MTLCommandBuffer) {
        let faces = frame.stand.plinth.build_faces(eye: frame.stand.eye, bottom: frame.size.height)
        guard let encoder = _open_pass(targets.picture, load: .dontCare, commands: commands) else { return }
        defer { encoder.endEncoding() }
        _use(.WALL, setup: room, on: encoder)
        encoder.setFragmentTexture(targets.light_map, index: 0)
        encoder.setFragmentTexture(_paint, index: 1)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        guard let corners = _load_list(faces) else { return }
        _use(.PLINTH, setup: room, on: encoder)
        encoder.setVertexBuffer(corners, offset: 0, index: 0)
        _send_setup(room, to: encoder.setVertexBytes, index: 1)
        encoder.setFragmentTexture(_top_light, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: faces.count)
    }

    private func _draw_crystal(room: Data, targets: RoomTargets, commands: any MTLCommandBuffer) {
        guard let encoder = _open_pass(targets.picture, load: .load, commands: commands) else { return }
        _use(.CRYSTAL, setup: room, on: encoder)
        encoder.setFragmentTexture(targets.backdrop, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.endEncoding()
    }

    private func _draw_screen(room: Data, targets: RoomTargets, commands: any MTLCommandBuffer) {
        guard let encoder = _open_pass(targets.screen, load: .dontCare, commands: commands) else { return }
        _use(.SCREEN, setup: room, on: encoder)
        encoder.setFragmentTexture(targets.picture, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
    }

    /// Copies only the part that the crystal can see.
    private func _copy_picture(_ frame: RoomFrame, targets: RoomTargets, commands: any MTLCommandBuffer) {
        let margin = frame.stand.unit * _COPY_MARGIN
        let near = frame.stand.box.insetBy(dx: -margin, dy: -margin)
        let pixels = near.applying(CGAffineTransform(scaleX: frame.density, y: frame.density)).integral
        let part = pixels.intersection(CGRect(x: 0, y: 0, width: targets.picture.width, height: targets.picture.height))
        guard !part.isEmpty else { return }
        let origin = MTLOrigin(x: Int(part.minX), y: Int(part.minY), z: 0)
        let size = MTLSize(width: Int(part.width), height: Int(part.height), depth: 1)
        _copy_part(targets.picture, to: targets.backdrop, origin: origin, size: size, commands: commands)
    }

    // MARK: - Tools

    private func _open_pass(
        _ target: any MTLTexture,
        load: MTLLoadAction,
        commands: any MTLCommandBuffer
    ) -> (any MTLRenderCommandEncoder)? {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = load
        pass.colorAttachments[0].storeAction = .store
        return commands.makeRenderCommandEncoder(descriptor: pass)
    }

    private func _use(_ pass: _Pass, on encoder: any MTLRenderCommandEncoder) {
        guard let pipeline = _pipelines[pass] else { return }
        encoder.setRenderPipelineState(pipeline)
    }

    /// Both shaders of the pass get the setup in buffer 0.
    private func _use(_ pass: _Pass, setup: Data, on encoder: any MTLRenderCommandEncoder) {
        _use(pass, on: encoder)
        _send_setup(setup, to: encoder.setVertexBytes, index: 0)
        _send_setup(setup, to: encoder.setFragmentBytes, index: 0)
    }

    private func _send_setup(_ setup: Data, to send: (UnsafeRawPointer, Int, Int) -> Void, index: Int) {
        setup.withUnsafeBytes { bytes in
            guard let start = bytes.baseAddress else { return }
            send(start, bytes.count, index)
        }
    }

    /// nil for an empty list. Then there is nothing to draw.
    private func _load_list<Row: BitwiseCopyable>(_ rows: [Row]) -> (any MTLBuffer)? {
        guard !rows.isEmpty else { return nil }
        return device.makeBuffer(bytes: rows, length: rows.count * MemoryLayout<Row>.stride)
    }

    private func _fill_levels(_ targets: [any MTLTexture], commands: any MTLCommandBuffer) {
        guard let encoder = commands.makeBlitCommandEncoder() else { return }
        for target in targets where target.mipmapLevelCount > 1 { encoder.generateMipmaps(for: target) }
        encoder.endEncoding()
    }

    private func _copy_part(
        _ source: any MTLTexture,
        to target: any MTLTexture,
        origin: MTLOrigin,
        size: MTLSize,
        commands: any MTLCommandBuffer
    ) {
        guard let encoder = commands.makeBlitCommandEncoder() else { return }
        encoder.copy(
            from: source, sourceSlice: 0, sourceLevel: 0, sourceOrigin: origin, sourceSize: size,
            to: target, destinationSlice: 0, destinationLevel: 0, destinationOrigin: origin
        )
        encoder.endEncoding()
    }
}

@MainActor
private func _open_renderer() -> Renderer? {
    do {
        return try Renderer()
    } catch {
        Logger(subsystem: "facet", category: "renderer").error("Metal is not available: \(String(describing: error))")
        return nil
    }
}

private func _build_pipeline(_ pass: _Pass, library: any MTLLibrary) throws -> any MTLRenderPipelineState {
    guard let recipe = _RECIPES[pass] else { throw _DrawError.NO_RECIPE(pass) }
    let plan = MTLRenderPipelineDescriptor()
    plan.vertexFunction = library.makeFunction(name: recipe.vertex)
    plan.fragmentFunction = library.makeFunction(name: recipe.fragment)
    plan.colorAttachments[0].pixelFormat = recipe.format
    _set_blend(recipe.blend, on: plan.colorAttachments[0])
    return try library.device.makeRenderPipelineState(descriptor: plan)
}

/// The colors are multiplied with their cover already. Thus the source factor is always 1.
private func _set_blend(_ blend: _Blend, on target: MTLRenderPipelineColorAttachmentDescriptor) {
    target.isBlendingEnabled = blend != .REPLACE
    target.sourceRGBBlendFactor = .one
    target.sourceAlphaBlendFactor = .one
    let factor: MTLBlendFactor = blend == .LAY_OVER ? .oneMinusSourceAlpha : .one
    target.destinationRGBBlendFactor = factor
    target.destinationAlphaBlendFactor = factor
}

private func _create_target(
    _ device: any MTLDevice,
    _ format: MTLPixelFormat,
    width: Int,
    height: Int,
    levels: Int = 1
) throws -> any MTLTexture {
    let plan = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width, height: height, mipmapped: false)
    plan.mipmapLevelCount = min(levels, _count_levels(width, height))
    plan.usage = [.renderTarget, .shaderRead]
    plan.storageMode = .private
    guard let target = device.makeTexture(descriptor: plan) else { throw _DrawError.NO_TEXTURE }
    return target
}

private func _create_paint(_ device: any MTLDevice) throws -> any MTLTexture {
    let plan = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: PAINT_SIZE, height: PAINT_SIZE, mipmapped: false)
    guard let paint = device.makeTexture(descriptor: plan) else { throw _DrawError.NO_TEXTURE }
    paint.replace(region: MTLRegionMake2D(0, 0, PAINT_SIZE, PAINT_SIZE), mipmapLevel: 0, withBytes: draw_relief(), bytesPerRow: PAINT_SIZE * 4)
    return paint
}

/// The number of copies until the smallest one has a side of one texel.
private func _count_levels(_ width: Int, _ height: Int) -> Int {
    Int(log2(Double(max(width, height)))) + 1
}
