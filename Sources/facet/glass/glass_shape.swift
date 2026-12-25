/// The shapes of Facet. All of them have the corners of the settings.

import SwiftUI

/// A flat piece, such as a track, a thumb or a selected row. It has the color of the text around it.
struct Plate: View {
    /// Without a radius, the ends are as round as possible.
    var radius = Double.infinity
    @Environment(\.glass_settings) private var _settings

    var body: some View {
        GlassShape(radius: radius, corner: _settings.corner)
    }
}

/// The outline of a piece of glass. Its corners agree with those in glass.metal.
struct GlassShape: InsettableShape {
    let radius: Double
    let corner: GlassCorner
    private var _inset = 0.0

    private static let _STEPS = 24

    init(radius: Double, corner: GlassCorner) {
        self.radius = radius
        self.corner = corner
    }

    func inset(by amount: CGFloat) -> GlassShape {
        var smaller = self
        smaller._inset += amount
        return smaller
    }

    func path(in rect: CGRect) -> Path {
        let frame = rect.insetBy(dx: _inset, dy: _inset)
        let radius = max(min(radius - _inset, min(frame.width, frame.height) / 2), 0)
        let is_plain = corner == .ROUND || radius == 0
        if is_plain { return Path(roundedRect: frame, cornerRadius: radius, style: .circular) }
        let middles = [
            CGPoint(x: frame.maxX - radius, y: frame.minY + radius),
            CGPoint(x: frame.maxX - radius, y: frame.maxY - radius),
            CGPoint(x: frame.minX + radius, y: frame.maxY - radius),
            CGPoint(x: frame.minX + radius, y: frame.minY + radius),
        ]
        var path = Path()
        path.addLines(middles.enumerated().flatMap { _draw_corner($1, radius: radius, turns: $0) })
        path.closeSubpath()
        return path
    }

    /// The points of the top right corner, after a number of quarter turns.
    private func _draw_corner(_ middle: CGPoint, radius: Double, turns: Int) -> [CGPoint] {
        (0...Self._STEPS).map { step in
            let angle = Double(step) / Double(Self._STEPS) * .pi / 2
            var spot = CGPoint(x: pow(sin(angle), 2 / corner.power), y: -pow(max(cos(angle), 0), 2 / corner.power))
            for _ in 0..<turns { spot = CGPoint(x: -spot.y, y: spot.x) }
            return CGPoint(x: middle.x + spot.x * radius, y: middle.y + spot.y * radius)
        }
    }
}
