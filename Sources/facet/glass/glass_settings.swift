/// The values that make the glass. All parts below a view share them.

import SwiftUI

public struct GlassSettings: Hashable, Sendable {
    /// How far the edge of the glass moves the picture behind it.
    public var bend = 2.8
    /// How far red light and blue light go apart.
    public var dispersion = 2.4
    /// Blur behind the controls and the cards, in points.
    public var frost = 2.0
    /// Share of the light that goes through the glass.
    public var gain = 0.5
    /// Light on the edge of a control.
    public var shine = 0.8
    /// Light on the edge of a card, a menu, a sheet or a dialog.
    public var shine_deep = 0.6
    public var corner = GlassCorner.ROUND

    public init() {}
}

/// The shape of all corners.
public enum GlassCorner: CaseIterable, Sendable {
    case ROUND
    /// Between a circle and a square.
    case SQUIRCLE
    /// Cut straight, like the crystal.
    case CUT

    /// A corner is the curve x^power + y^power = 1.
    var power: Double {
        switch self {
        case .ROUND: 2
        case .SQUIRCLE: 4
        case .CUT: 1
        }
    }
}

extension EnvironmentValues {
    @Entry var glass_settings = GlassSettings()
    /// True for the parts on a card or in a menu. That glass bends the light already.
    @Entry var is_on_glass = false
}

extension View {
    public func glass_settings(_ settings: GlassSettings) -> some View {
        environment(\.glass_settings, settings)
    }
}
