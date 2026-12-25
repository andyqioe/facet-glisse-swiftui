/// Splits white light into a few color samples. The sum of all samples is white again.

import Foundation

let COLOR_COUNT = 8

/// Position 0 is red, position 1 is violet.
private struct _Band {
    let peak: Double
    let width: Double
}

private let _BANDS = [_Band(peak: 0.1, width: 0.24), _Band(peak: 0.47, width: 0.2), _Band(peak: 0.86, width: 0.22)]

/// One tint for each color sample. w is not used.
func split_white() -> [SIMD4<Float>] {
    let columns = _BANDS.map(_sample_band)
    return (0..<COLOR_COUNT).map { SIMD4(columns[0][$0], columns[1][$0], columns[2][$0], 0) }
}

private func _sample_band(_ band: _Band) -> [Float] {
    let samples = (0..<COLOR_COUNT).map { index in
        let place = (Double(index) + 0.5) / Double(COLOR_COUNT)
        return exp(-pow((place - band.peak) / band.width, 2))
    }
    let total = samples.reduce(0, +)
    return samples.map { Float($0 / total) }
}
