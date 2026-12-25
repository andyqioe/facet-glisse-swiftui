/// One piece of glass in front of a room: a Metal layer that shows the room behind it, bent at the edge.

import SwiftUI
import UIKit

/// The picture of the room that the glass reads.
struct RoomPicture {
    /// Each new picture has a new number.
    let id: Int
    let size: CGSize
    let screen: any MTLTexture
}

/// Where the reader sees the glass, in the room.
struct PanePlace {
    let frame: CGRect
    /// True while Core Animation moves the glass.
    let is_moving: Bool
}

final class PaneView: UIView {
    /// What the layer shows. The glass does not draw the same picture again.
    private struct _Shot: Equatable {
        let look: GlassLook
        let size: CGSize
        let place: CGRect
        let picture_id: Int
    }

    var look: GlassLook {
        didSet { _refresh(is_new: look != oldValue) }
    }

    private weak var _stage: RoomStage?
    private var _shot: _Shot?

    init(look: GlassLook, stage: RoomStage) {
        self.look = look
        _stage = stage
        super.init(frame: .zero)
        prepare_layer(_canvas)
        _canvas.isOpaque = false
        isUserInteractionEnabled = false
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Facet does not use storyboards.")
    }

    override static var layerClass: AnyClass {
        CAMetalLayer.self
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard let _stage else { return }
        if window == nil { return _stage.remove_pane(self) }
        _stage.add_pane(self)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        _refresh(is_new: _shot?.size != bounds.size)
    }

    /// While Core Animation moves a layer, only its presentation layer has the correct place.
    func find_place(in room: UIView) -> PanePlace {
        let is_moving = sequence(first: layer as CALayer, next: \.superlayer).contains { $0.animationKeys()?.isEmpty == false }
        guard is_moving, let shown = layer.presentation(), let shown_room = room.layer.presentation() else {
            return PanePlace(frame: layer.convert(bounds, to: room.layer), is_moving: is_moving)
        }
        return PanePlace(frame: shown.convert(shown.bounds, to: shown_room), is_moving: true)
    }

    /// Returns nil when the glass shows this picture already, or when nobody can see it.
    func draw(
        _ place: PanePlace,
        picture: RoomPicture,
        renderer: Renderer,
        commands: any MTLCommandBuffer
    ) -> (any CAMetalDrawable)? {
        let shot = _Shot(look: look, size: bounds.size, place: place.frame, picture_id: picture.id)
        let is_visible = !bounds.isEmpty && place.frame.intersects(CGRect(origin: .zero, size: picture.size))
        guard is_visible, shot != _shot else { return nil }
        let density = traitCollection.displayScale
        _canvas.drawableSize = CGSize(width: (shot.size.width * density).rounded(.up), height: (shot.size.height * density).rounded(.up))
        guard let drawable = _canvas.nextDrawable() else { return nil }
        let setup = GlassSetup(look: look, size: shot.size, place: shot.place, room_size: picture.size, density: density)
        renderer.draw_glass(setup, screen: picture.screen, into: drawable.texture, commands: commands)
        _shot = shot
        return drawable
    }

    private var _canvas: CAMetalLayer {
        layer as! CAMetalLayer
    }

    private func _refresh(is_new: Bool) {
        guard is_new else { return }
        _stage?.refresh()
    }
}

struct PaneCanvas: UIViewRepresentable {
    let look: GlassLook
    let stage: RoomStage

    func makeUIView(context: Context) -> PaneView {
        PaneView(look: look, stage: stage)
    }

    func updateUIView(_ view: PaneView, context: Context) {
        view.look = look
    }
}
