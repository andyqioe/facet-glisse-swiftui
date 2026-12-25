/// Keeps the picture of a room correct, and the picture of each piece of glass in front of it.
///
/// The room and its glass are separate layers. All of them get their new pictures in the same transaction,
/// thus the glass never shows an old room.

import SwiftUI
import UIKit

final class RoomView: UIView {
    /// What the layer shows. The room does not draw the same picture again.
    private struct _Shot: Equatable {
        let size: CGSize
        let density: Double
        let scene: RoomScene
    }

    /// Above this number of pixels, a small GPU becomes slow.
    private static let _MAX_PIXELS = 5e6
    /// After a pause, the first step of a movement is not longer than this.
    private static let _MAX_STEP_MS = 34.0

    private let _stage: RoomStage
    private var _target = RoomScene()
    private var _shot: _Shot?
    private var _targets: RoomTargets?
    private var _picture_count = 0
    private var _pace = Pace()
    private var _clock: UIUpdateLink?
    private var _time = CACurrentMediaTime()
    private var _last_time = CACurrentMediaTime()

    init(stage: RoomStage) {
        _stage = stage
        super.init(frame: .zero)
        backgroundColor = UIColor(Tint.WALL_COOL.color)
        prepare_layer(_canvas)
        _canvas.isOpaque = true
        _canvas.framebufferOnly = false
        stage.set_room(self)
        _start_clock()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Facet does not use storyboards.")
    }

    override static var layerClass: AnyClass {
        CAMetalLayer.self
    }

    /// Core Animation calls this after the other views have their places, and before the screen shows them.
    override func layoutSubviews() {
        super.layoutSubviews()
        _draw()
    }

    /// The first scene is there at once. After that, the light and the crystal move to each new scene.
    func show(_ scene: RoomScene) {
        _target = scene
        setNeedsLayout()
    }

    private var _canvas: CAMetalLayer {
        layer as! CAMetalLayer
    }

    private var _can_draw: Bool {
        let is_in_front = window?.windowScene.map { $0.activationState != .background } ?? false
        return is_in_front && !bounds.isEmpty
    }

    /// The clock runs only while the screen changes. A still page does not use the GPU.
    private func _start_clock() {
        let clock = UIUpdateLink(view: self)
        clock.addAction(to: .beforeCATransactionCommit) { [weak self] _, info in
            self?._time = info.modelTime
            self?.setNeedsLayout()
        }
        clock.isEnabled = true
        _clock = clock
    }

    // MARK: - Pictures

    private func _draw() {
        guard let renderer = Renderer.shared, _can_draw, let commands = renderer.start_commands() else { return }
        let picture = _draw_room(_step_scene(), renderer: renderer, commands: commands)
        let panes = _stage.panes.map { ($0, $0.find_place(in: self)) }
        let glass = panes.map { _draw_pane($0, place: $1, renderer: renderer, commands: commands) }
        _clock?.requiresContinuousUpdates = _shot?.scene != _target || panes.contains { $1.is_moving }
        _show(([picture] + glass).compactMap(\.self), commands: commands)
    }

    /// Returns nil when the room shows this scene already.
    private func _draw_room(_ scene: RoomScene, renderer: Renderer, commands: any MTLCommandBuffer) -> (any CAMetalDrawable)? {
        let shot = _Shot(size: bounds.size, density: _find_density(is_moving: scene != _target), scene: scene)
        guard shot != _shot, let targets = _fit_targets(shot, renderer: renderer), let drawable = _canvas.nextDrawable() else {
            return nil
        }
        let stand = plan_stand(size: shot.size, scene: scene)
        let frame = RoomFrame(size: shot.size, density: shot.density, scene: scene, stand: stand)
        renderer.draw_room(frame, into: targets, commands: commands)
        renderer.copy_texture(targets.screen, to: drawable.texture, commands: commands)
        _watch_pace(commands)
        _shot = shot
        _picture_count += 1
        return drawable
    }

    private func _draw_pane(
        _ pane: PaneView,
        place: PanePlace,
        renderer: Renderer,
        commands: any MTLCommandBuffer
    ) -> (any CAMetalDrawable)? {
        guard let screen = _targets?.screen else { return nil }
        let view = RoomPicture(id: _picture_count, size: bounds.size, screen: screen)
        return pane.draw(place, picture: view, renderer: renderer, commands: commands)
    }

    /// The new pictures go into the transaction that is open now.
    private func _show(_ drawables: [any CAMetalDrawable], commands: any MTLCommandBuffer) {
        guard !drawables.isEmpty else { return }
        commands.commit()
        commands.waitUntilScheduled()
        for drawable in drawables { drawable.present() }
    }

    private func _step_scene() -> RoomScene {
        let elapsed_ms = min((_time - _last_time) * 1000, Self._MAX_STEP_MS)
        _last_time = _time
        guard let shown = _shot?.scene, !UIAccessibility.isReduceMotionEnabled else { return _target }
        return shown.step_toward(_target, elapsed_ms: elapsed_ms)
    }

    private func _find_density(is_moving: Bool) -> Double {
        let limit = sqrt(Self._MAX_PIXELS / (bounds.width * bounds.height))
        return min(traitCollection.displayScale, limit) * (is_moving ? _pace.quality : 1)
    }

    private func _fit_targets(_ shot: _Shot, renderer: Renderer) -> RoomTargets? {
        let is_same_size = shot.size == _shot?.size && shot.density == _shot?.density
        if is_same_size, let _targets { return _targets }
        _targets = try? renderer.create_targets(size: shot.size, density: shot.density)
        if let screen = _targets?.screen { _canvas.drawableSize = CGSize(width: screen.width, height: screen.height) }
        return _targets
    }

    private func _watch_pace(_ commands: any MTLCommandBuffer) {
        commands.addCompletedHandler { [weak self] commands in
            let gpu_ms = (commands.gpuEndTime - commands.gpuStartTime) * 1000
            Task { @MainActor [weak self] in self?._pace.note_frame(gpu_ms: gpu_ms) }
        }
    }
}

/// The settings that all layers of Facet have in common.
@MainActor
func prepare_layer(_ canvas: CAMetalLayer) {
    canvas.device = Renderer.shared?.device
    canvas.pixelFormat = Renderer.SCREEN_FORMAT
    canvas.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
    canvas.presentsWithTransaction = true
}

struct RoomCanvas: UIViewRepresentable {
    let scene: RoomScene
    let stage: RoomStage

    func makeUIView(context: Context) -> RoomView {
        RoomView(stage: stage)
    }

    func updateUIView(_ view: RoomView, context: Context) {
        view.show(scene)
    }
}
