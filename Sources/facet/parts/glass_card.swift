/// One plain piece of glass. Use it as a card below your text.

import SwiftUI

public enum CardVariant: CaseIterable, Sendable {
    /// For a card with controls or short text.
    case DEFAULT
    /// For long text. It has more frost.
    case REGULAR
    /// For one large word, or for a lens.
    case CLEAR

    var kind: GlassKind {
        switch self {
        case .DEFAULT: .CARD
        case .REGULAR: .REGULAR
        case .CLEAR: .CLEAR
        }
    }
}

public struct GlassCard<Content: View>: View {
    private let _variant: CardVariant
    private let _padding: Double
    private let _radius: Double
    private let _content: Content

    public init(
        _ variant: CardVariant = .DEFAULT,
        padding: Double = Gap.PART,
        radius: Double = CARD_RADIUS,
        @ViewBuilder content: () -> Content
    ) {
        _variant = variant
        _padding = padding
        _radius = radius
        _content = content()
    }

    public var body: some View {
        _content
            .text_style(.LABEL)
            .environment(\.is_on_glass, true)
            .padding(_padding)
            .background { Pane(kind: _variant.kind, radius: _radius) }
    }
}

/// The corners of a card, in points.
public let CARD_RADIUS = 24.0
