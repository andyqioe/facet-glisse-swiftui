/// Makes the relief of the wall paint: small soft bumps, as a roller leaves them.

import Foundation

/// One texel is one point. The texture repeats without a seam.
let PAINT_SIZE = 256
private let _FINE_BLUR = 1
private let _COARSE_BLUR = 3
private let _SLOPE_GAIN: Float = 420
private let _TONE_GAIN: Float = 300
private let _SEED: UInt32 = 7
private let _NOISE_FACTOR: UInt32 = 1_664_525
private let _NOISE_STEP: UInt32 = 1_013_904_223

/// Four bytes for each texel: the slope across, the slope along, the height, and 255.
func draw_relief() -> [UInt8] {
    let noise = _make_noise()
    let fine = _blur(noise, radius: _FINE_BLUR)
    let coarse = _blur(noise, radius: _COARSE_BLUR)
    let height = zip(fine, coarse).map { $0 - $1 }
    return height.indices.flatMap { index in
        let x = index % PAINT_SIZE
        let y = index / PAINT_SIZE
        let slope_x = height[_wrap(x + 1, y)] - height[_wrap(x - 1, y)]
        let slope_y = height[_wrap(x, y + 1)] - height[_wrap(x, y - 1)]
        return [_to_byte(slope_x * _SLOPE_GAIN), _to_byte(slope_y * _SLOPE_GAIN), _to_byte(height[index] * _TONE_GAIN), 255]
    }
}

/// The numbers look random, but they are the same each time. Thus the wall is the same after each start.
private func _make_noise() -> [Float] {
    var state = _SEED
    return (0..<PAINT_SIZE * PAINT_SIZE).map { _ in
        state = state &* _NOISE_FACTOR &+ _NOISE_STEP
        return Float(state) / Float(UInt32.max) - 0.5
    }
}

private func _blur(_ source: [Float], radius: Int) -> [Float] {
    let across = _blur_line(source, radius: radius) { x, y, step in _wrap(x + step, y) }
    return _blur_line(across, radius: radius) { x, y, step in _wrap(x, y + step) }
}

private func _blur_line(_ source: [Float], radius: Int, locate: (Int, Int, Int) -> Int) -> [Float] {
    source.indices.map { index in
        var sum: Float = 0
        for step in -radius...radius { sum += source[locate(index % PAINT_SIZE, index / PAINT_SIZE, step)] }
        return sum / Float(2 * radius + 1)
    }
}

private func _wrap(_ x: Int, _ y: Int) -> Int {
    (y + PAINT_SIZE) % PAINT_SIZE * PAINT_SIZE + (x + PAINT_SIZE) % PAINT_SIZE
}

private func _to_byte(_ value: Float) -> UInt8 {
    UInt8(max(0, min(255, (128 + value).rounded())))
}
