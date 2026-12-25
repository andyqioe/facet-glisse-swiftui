/// What a room shows: where the lamp is, and how the crystal stands.

import Foundation

/// Where the lamp is, in degrees: to the right of the reader, and above the floor.
public struct Lamp: Hashable, Sendable {
    public var side: Double
    public var height: Double

    public init(side: Double, height: Double) {
        self.side = side
        self.height = height
    }

    // Three lamps that give good light.
    public static let MORNING = Lamp(side: 48, height: 21)
    public static let NOON = Lamp(side: 30, height: 36)
    public static let EVENING = Lamp(side: 40, height: 6)
}

public struct RoomScene: Hashable, Sendable {
    public var lamp: Lamp
    /// Brightness of the lamp. 0 is off, and 1 is the brightness that all colors are made for.
    public var power: Double
    /// Turn of the crystal on its plinth, in degrees.
    public var turn: Double
    /// Difference between the refraction of red light and of blue light. It makes the colored fringes.
    public var fire: Double
    /// Where the crystal stands, from the left edge of the room (0) to the right edge (1).
    public var place: Double
    /// Size of the crystal. At 1, it is about half as high as the room.
    /// On an iPhone, the reader sees all of the crystal at the usual size.
    public var zoom: Double

    public init(
        lamp: Lamp = .MORNING,
        power: Double = 1,
        turn: Double = 80,
        fire: Double = 0.02,
        place: Double = 0.6,
        zoom: Double = 0.85
    ) {
        self.lamp = lamp
        self.power = power
        self.turn = turn
        self.fire = fire
        self.place = place
        self.zoom = zoom
    }

    /// Moves the scene nearer to its target. The last step returns the target itself.
    func step_toward(_ target: RoomScene, elapsed_ms: Double) -> RoomScene {
        let is_near = _TRACKS.allSatisfy { abs(target[keyPath: $0.path] - self[keyPath: $0.path]) < $0.rest }
        if is_near { return target }
        let share = 1 - exp(-elapsed_ms / _EASE_MS)
        return _TRACKS.reduce(into: self) { scene, track in
            scene[keyPath: track.path] += (target[keyPath: track.path] - self[keyPath: track.path]) * share
        }
    }
}

/// One number of the scene. A difference smaller than `rest` is not visible.
private struct _Track: Sendable {
    let path: WritableKeyPath<RoomScene, Double> & Sendable
    let rest: Double
}

private let _EASE_MS = 150.0
private let _TRACKS = [
    _Track(path: \.lamp.side, rest: 0.02),
    _Track(path: \.lamp.height, rest: 0.02),
    _Track(path: \.power, rest: 2e-3),
    _Track(path: \.turn, rest: 0.05),
    _Track(path: \.fire, rest: 1e-4),
    _Track(path: \.place, rest: 1e-4),
    _Track(path: \.zoom, rest: 1e-3),
]
