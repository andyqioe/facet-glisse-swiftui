/// Does one action when you press it.

import SwiftUI

public enum ButtonVariant: CaseIterable, Sendable {
    case GLASS
    /// For the main action. Use one filled button in a view.
    case FILLED
}

public struct GlassButton: View {
    private let _label: String
    private let _icon: Image?
    private let _paint: ButtonPaint
    private let _role: ButtonRole?
    private let _is_loading: Bool
    private let _is_round: Bool
    private let _run: () -> Void

    /// Give the role `.destructive` only to an action that deletes something.
    /// While `is_loading` is true, the button shows a spinner, and you cannot press it.
    /// A round button shows only its icon. Then the label is its name for VoiceOver.
    public init(
        _ label: String,
        icon: Image? = nil,
        variant: ButtonVariant = .GLASS,
        role: ButtonRole? = nil,
        is_loading: Bool = false,
        is_round: Bool = false,
        run: @escaping () -> Void = {}
    ) {
        _label = label
        _icon = icon
        _paint = ButtonPaint(variant: variant, role: role)
        _role = role
        _is_loading = is_loading
        _is_round = is_round
        _run = run
    }

    public var body: some View {
        Button(role: _role, action: _run) {
            HStack(spacing: Gap.TIGHT) {
                if _is_loading { GlassSpinner(size: .SMALL) }
                if !_is_loading { _icon }
                if !_is_round { Text(_label) }
            }
        }
        .buttonStyle(GlassButtonStyle(paint: _paint, shape: _is_round ? .ROUND : .LABEL))
        .accessibilityLabel(_label)
        .allowsHitTesting(!_is_loading)
        .accessibilityAddTraits(_is_loading ? .updatesFrequently : [])
    }
}

enum ButtonPaint {
    case GLASS, GOLD, EMBER

    init(variant: ButtonVariant, role: ButtonRole?) {
        if role == .destructive { self = .EMBER; return }
        self = variant == .FILLED ? .GOLD : .GLASS
    }

    /// nil keeps the glass.
    var fill: Tint? {
        switch self {
        case .GLASS: nil
        case .GOLD: .GOLD
        case .EMBER: .EMBER
        }
    }
}

enum ButtonShape {
    /// As wide as its label.
    case LABEL
    /// As wide as the space that it gets.
    case WIDE
    case ROUND
}

/// The look of all buttons. The glass lights up at once, and it becomes dark slowly.
struct GlassButtonStyle: ButtonStyle {
    let paint: ButtonPaint
    var shape = ButtonShape.LABEL

    @Environment(\.isEnabled) private var _is_enabled
    @Environment(\.controlSize) private var _size

    func makeBody(configuration: Configuration) -> some View {
        let height = _HEIGHTS[_size] ?? 40
        configuration.label
            .text_style(.LABEL)
            .lineLimit(1)
            .foregroundStyle(paint == .GOLD ? Tint.UMBER : Tint.IVORY)
            .padding(.horizontal, shape == .ROUND ? 0 : 16)
            .frame(minWidth: height, maxWidth: shape == .WIDE ? .infinity : nil, minHeight: height)
            .background { ButtonGlass(paint: paint, radius: height / 2, is_lit: configuration.isPressed) }
            .opacity(_is_enabled ? 1 : DISABLED_OPACITY)
            .frame(minHeight: MIN_TOUCH)
            .contentShape(.rect)
            .padding(.vertical, (height - MIN_TOUCH) / 2)
    }
}

/// The glass of a button, below its color.
struct ButtonGlass: View {
    let paint: ButtonPaint
    let radius: Double
    let is_lit: Bool
    @Environment(\.glass_settings) private var _settings

    var body: some View {
        Pane(kind: .CONTROL, radius: radius, is_lit: is_lit)
        if let fill = paint.fill {
            GlassShape(radius: radius, corner: _settings.corner)
                .fill(fill)
                .brightness(is_lit ? -0.08 : 0)
                .overlay { Pane(kind: .CLEAR, radius: radius).environment(\.is_on_glass, true) }
        }
    }
}

private let _HEIGHTS: [ControlSize: Double] = [.mini: 28, .small: 32, .regular: 40, .large: 48, .extraLarge: 56]
/// A finger needs a target that is not smaller than this. The space around a small button is also a part of it.
let MIN_TOUCH = 44.0
