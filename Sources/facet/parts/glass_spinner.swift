/// Shows that something loads, when you do not know how long it takes.

import SwiftUI

public enum SpinnerSize: CaseIterable, Sendable {
    case SMALL, MEDIUM, LARGE

    var points: Double {
        switch self {
        case .SMALL: 16
        case .MEDIUM: 20
        case .LARGE: 32
        }
    }
}

public struct GlassSpinner: View {
    private let _size: SpinnerSize

    private static let _SPOKES = 8
    private static let _TURN_SECONDS = 0.8

    public init(size: SpinnerSize = .MEDIUM) {
        _size = size
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: Self._TURN_SECONDS / Double(Self._SPOKES))) { time in
            let turn = time.date.timeIntervalSinceReferenceDate / Self._TURN_SECONDS
            let first = Int((turn * Double(Self._SPOKES)).rounded()) % Self._SPOKES
            ZStack {
                ForEach(0..<Self._SPOKES, id: \.self) { _draw_spoke($0, first: first) }
            }
        }
        .frame(width: _size.points, height: _size.points)
        .accessibilityElement()
        .accessibilityLabel("Loading")
        .accessibilityAddTraits(.updatesFrequently)
    }

    /// The first spoke is the brightest. The spokes behind it become weaker.
    private func _draw_spoke(_ index: Int, first: Int) -> some View {
        let age = (first - index + Self._SPOKES) % Self._SPOKES
        return Capsule()
            .frame(width: _size.points * 0.1, height: _size.points * 0.28)
            .offset(y: -_size.points * 0.35)
            .rotationEffect(.degrees(Double(index) / Double(Self._SPOKES) * 360))
            .opacity(1 - Double(age) * 0.11)
    }
}
