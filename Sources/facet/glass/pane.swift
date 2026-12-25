/// A piece of glass that fills the place that it gets. All parts of Facet use it.
///
/// It stops the finger. Thus a drag on a card does not turn the crystal behind it.

import SwiftUI

/// What a piece of glass is for.
enum GlassKind: CaseIterable {
    case CONTROL, CARD, REGULAR, CLEAR, MENU, SHEET, WINDOW
}

private struct _Recipe {
    let tint: Tint
    var lit_tint = Tint.SMOKE_LIT
    /// nil takes the frost of the settings.
    var frost: Double?
    /// nil takes the gain of the settings.
    var gain: Double?
    var is_card = true
    /// The color of a reader who asks for glass that is not transparent.
    var solid = Tint.WALL_DEEP
}

private let _RECIPES: [GlassKind: _Recipe] = [
    .CONTROL: _Recipe(tint: .SMOKE, is_card: false, solid: .SOLID_CONTROL),
    .CARD: _Recipe(tint: .SMOKE_DEEP),
    .REGULAR: _Recipe(tint: .SMOKE_DEEP, frost: 16),
    .CLEAR: _Recipe(tint: .CLEAR, lit_tint: .CLEAR_LIT, frost: 0.5, gain: 1),
    .MENU: _Recipe(tint: .SMOKE_DEEP, frost: 12),
    .SHEET: _Recipe(tint: .SMOKE_DEEP, frost: 16),
    .WINDOW: _Recipe(tint: .SMOKE_DEEP, frost: 30),
]

struct Pane: View {
    let kind: GlassKind
    let radius: Double
    var is_lit = false

    @Environment(\.glass_settings) private var _settings
    @Environment(\.room_stage) private var _stage
    @Environment(\.is_on_glass) private var _is_on_glass
    @Environment(\.displayScale) private var _density
    @Environment(\.accessibilityReduceTransparency) private var _is_opaque
    @Environment(\.colorSchemeContrast) private var _contrast

    var body: some View {
        let shape = GlassShape(radius: radius, corner: _settings.corner)
        ZStack {
            shape.inset(by: -_LINE_WIDTH / 2).stroke(Tint.HAIRLINE, lineWidth: _LINE_WIDTH)
            _fill(shape)
        }
        .animation(is_lit ? nil : .easeOut(duration: 0.2), value: is_lit)
        .allowsHitTesting(false)
        .background { Color.clear.contentShape(shape) }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func _fill(_ shape: GlassShape) -> some View {
        let is_solid = _is_opaque || _contrast == .increased
        if let recipe = _RECIPES[kind] {
            if is_solid {
                shape.fill(is_lit ? Tint.SOLID_LIT : recipe.solid).strokeBorder(Tint.IVORY.fade(0.5), lineWidth: 1)
            } else {
                _draw_glass(recipe, shape: shape)
            }
        }
    }

    @ViewBuilder
    private func _draw_glass(_ recipe: _Recipe, shape: GlassShape) -> some View {
        if let _stage, !_is_on_glass {
            PaneCanvas(look: _describe_look(recipe), stage: _stage)
        } else {
            shape.fill(_describe_layer())
        }
    }

    private func _describe_look(_ recipe: _Recipe) -> GlassLook {
        GlassLook(
            tint: is_lit ? recipe.lit_tint : recipe.tint,
            radius: radius,
            corner: _settings.corner,
            bend: _settings.bend,
            dispersion: _settings.dispersion,
            frost: recipe.frost ?? _settings.frost,
            gain: recipe.gain ?? _settings.gain,
            shine: recipe.is_card ? _settings.shine_deep : _settings.shine,
            is_card: recipe.is_card
        )
    }

    /// Glass on glass does not bend the light a second time. It is one light layer, with a rim of its own.
    private func _describe_layer() -> Shader {
        SHADERS.draw_layer(
            .boundingRect,
            .color((is_lit ? Tint.LAYER_LIT : Tint.LAYER).color),
            .float(radius),
            .float(_settings.corner.power),
            .float(_settings.shine),
            .float(_density)
        )
    }
}

private let _LINE_WIDTH = 0.5
let SHADERS = ShaderLibrary.bundle(.module)
