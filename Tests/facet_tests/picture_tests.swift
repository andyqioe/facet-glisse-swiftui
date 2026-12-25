/// Draws rooms on the GPU, and examines the pictures.

import CoreGraphics
import Foundation
import Metal
import Testing
import UIKit

@testable import facet

private let _SIZE = CGSize(width: 402, height: 874)

@MainActor
@Suite struct PictureTests {
    @Test("The GPU draws light on the wall")
    func draw_wall_light() throws {
        let lit = try _draw_picture(RoomScene())
        let dark = try _draw_picture(RoomScene(power: 0))
        try _save_picture(lit, name: "room_lit")
        try _save_picture(dark, name: "room_dark")
        #expect(_find_mean(lit) > _find_mean(dark) + 10)
        #expect(_find_mean(dark) > 30)
    }
}

private struct _Picture {
    let width: Int
    let height: Int
    /// Blue, green, red and alpha of each pixel.
    let bytes: [UInt8]
}

@MainActor
private func _draw_picture(_ scene: RoomScene) throws -> _Picture {
    let renderer = try #require(Renderer.shared)
    let targets = try renderer.create_targets(size: _SIZE, density: 2)
    let commands = try #require(renderer.start_commands())
    let frame = RoomFrame(size: _SIZE, density: 2, scene: scene, stand: plan_stand(size: _SIZE, scene: scene))
    renderer.draw_room(frame, into: targets, commands: commands)
    return try _read_texture(targets.screen, renderer: renderer, commands: commands)
}

@MainActor
private func _read_texture(_ source: any MTLTexture, renderer: Renderer, commands: any MTLCommandBuffer) throws -> _Picture {
    let row_bytes = (source.width * 4 + 255) / 256 * 256
    let buffer = try #require(renderer.device.makeBuffer(length: row_bytes * source.height))
    let encoder = try #require(commands.makeBlitCommandEncoder())
    encoder.copy(
        from: source, sourceSlice: 0, sourceLevel: 0, sourceOrigin: MTLOrigin(),
        sourceSize: MTLSize(width: source.width, height: source.height, depth: 1),
        to: buffer, destinationOffset: 0, destinationBytesPerRow: row_bytes, destinationBytesPerImage: 0
    )
    encoder.endEncoding()
    commands.commit()
    commands.waitUntilCompleted()
    if let error = commands.error { throw error }
    let start = buffer.contents().assumingMemoryBound(to: UInt8.self)
    let bytes = (0..<source.height).flatMap { row in
        Array(UnsafeBufferPointer(start: start + row * row_bytes, count: source.width * 4))
    }
    return _Picture(width: source.width, height: source.height, bytes: bytes)
}

private func _find_mean(_ picture: _Picture) -> Double {
    let sum = picture.bytes.reduce(0) { $0 + Int($1) }
    return Double(sum) / Double(picture.bytes.count) - 255 / 4
}

/// Set FACET_PICTURES to a folder to look at the pictures of the tests.
private func _save_picture(_ picture: _Picture, name: String) throws {
    guard let folder = ProcessInfo.processInfo.environment["FACET_PICTURES"] else { return }
    let layout = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue).union(.byteOrder32Little)
    let image = CGImage(
        width: picture.width, height: picture.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: picture.width * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: layout,
        provider: CGDataProvider(data: Data(picture.bytes) as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent
    )
    let jpeg = image.flatMap { UIImage(cgImage: $0).jpegData(compressionQuality: 0.85) }
    try jpeg?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).jpg"))
}
