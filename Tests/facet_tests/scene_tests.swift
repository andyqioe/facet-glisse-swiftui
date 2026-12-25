/// Examines how a scene changes, and where the crystal stands.

import Foundation
import Testing

@testable import facet

private let _FRAME_MS = 16.0
private let _FIRST = RoomScene(lamp: .MORNING, power: 1, turn: 80, fire: 0.02, place: 0.8, zoom: 1.7)
private let _TARGET = RoomScene(lamp: .EVENING, power: 0, turn: 20, fire: 0, place: 0.5, zoom: 1)
private let _SIZES = [CGSize(width: 402, height: 874), CGSize(width: 874, height: 402), CGSize(width: 1366, height: 1024)]

@Suite struct SceneTests {
    @Test("A scene gets to its target in less than 2 seconds")
    func reach_target() {
        #expect(Double(_list_steps().count) * _FRAME_MS < 2000)
        #expect(_TARGET.step_toward(_TARGET, elapsed_ms: _FRAME_MS) == _TARGET)
    }

    @Test("A value does not go past its target", arguments: [\RoomScene.lamp.side, \.lamp.height, \.power, \.turn, \.fire, \.place, \.zoom])
    func stop_at_target(path: KeyPath<RoomScene, Double> & Sendable) {
        let values = _list_steps().map { $0[keyPath: path] }
        #expect(zip(values, values.dropFirst()).allSatisfy { $1 <= $0 })
    }

    @Test("The crystal stands at its place", arguments: _SIZES)
    func place_crystal(size: CGSize) {
        let box = plan_stand(size: size, scene: RoomScene(place: 0.7, zoom: 1)).box
        #expect(abs(box.midX - 0.7 * size.width) < 0.08 * size.height)
        #expect(abs(box.height / size.height - 0.5) < 0.05)
    }
}

/// All scenes from the first to the last. The last one is the target.
private func _list_steps() -> [RoomScene] {
    var scenes = [_FIRST]
    while let last = scenes.last, last != _TARGET { scenes.append(last.step_toward(_TARGET, elapsed_ms: _FRAME_MS)) }
    return scenes
}
