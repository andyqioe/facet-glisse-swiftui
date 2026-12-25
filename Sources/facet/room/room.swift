/// The room behind the glass: a wall, a lamp, and a cut crystal that breaks the light into shards.

import SwiftUI

public struct Room<Content: View>: View {
    private let _scene: RoomScene
    private let _on_turn: ((Double) -> Void)?
    private let _content: Content
    @State private var _stage = RoomStage()
    /// The turn of the crystal when the finger came down. It goes away with the finger.
    @GestureState private var _first_turn: Double?

    /// When the scene changes, the light moves to its new place.
    /// Give `on_turn`, and the reader can turn the crystal with a drag. You get the new turn, in degrees.
    public init(_ scene: RoomScene = RoomScene(), on_turn: ((Double) -> Void)? = nil, @ViewBuilder content: () -> Content) {
        _scene = scene
        _on_turn = on_turn
        _content = content()
    }

    public var body: some View {
        _content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay_board()
            .background { _wall }
            .environment(\.room_stage, _stage)
            .environment(\.colorScheme, .dark)
            .foregroundStyle(Tint.IVORY)
            .tint(Tint.GOLD.color)
            .text_style(.BODY)
    }

    /// The layer for the finger is not the UIView. UIKit also gives a UIView the touches on plain SwiftUI content in front of it,
    /// such as the text on a card.
    private var _wall: some View {
        RoomCanvas(scene: _scene, stage: _stage)
            .allowsHitTesting(false)
            .overlay { Color.clear.contentShape(.rect).gesture(_drag, isEnabled: _on_turn != nil) }
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }

    private var _drag: some Gesture {
        DragGesture()
            .updating($_first_turn) { _, first_turn, _ in first_turn = first_turn ?? _scene.turn }
            .onChanged { _on_turn?((_first_turn ?? _scene.turn) + $0.translation.width * _DEGREES_PER_POINT) }
    }
}

private let _DEGREES_PER_POINT = 0.4
