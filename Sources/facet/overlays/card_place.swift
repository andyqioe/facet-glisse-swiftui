/// A card of glass for a menu or a list, beside the part that opened it.

import SwiftUI

struct CardPlace: Equatable {
    let frame: CGRect
    /// The point that the card grows out of, as a share of the board.
    let root: UnitPoint

    private static let _GAP = 8.0
    /// The card is not nearer to the edge of the board than this.
    private static let _MARGIN = 8.0

    /// The card goes below its source. When there is more space above, a card that is too high goes there.
    init(size: CGSize, source: CGRect, board: CGSize) {
        let space_below = max(board.height - source.maxY - Self._GAP - Self._MARGIN, 0)
        let space_above = max(source.minY - Self._GAP - Self._MARGIN, 0)
        let is_above = size.height > space_below && space_above > space_below
        let height = min(size.height, is_above ? space_above : space_below)
        let top = is_above ? source.minY - Self._GAP - height : source.maxY + Self._GAP
        let is_left_half = source.midX < board.width / 2
        let left = is_left_half ? source.minX : source.maxX - size.width
        let last_left = max(board.width - size.width - Self._MARGIN, Self._MARGIN)
        let free_left = min(max(left, Self._MARGIN), last_left)
        frame = CGRect(x: free_left, y: top, width: size.width, height: height)
        let root_x = min(max(source.midX, free_left), free_left + size.width)
        root = UnitPoint(x: root_x / max(board.width, 1), y: (is_above ? source.minY : source.maxY) / max(board.height, 1))
    }
}

extension OverlayPlan {
    /// A card that grows out of its source. `size` is the size of the card with all of its rows.
    @MainActor static func grow_card(
        size: CGSize,
        close: @escaping () -> Void,
        find_source: @escaping (BoardPlace) -> CGRect = { $0.source },
        @ViewBuilder draw: @escaping @MainActor (CardPlace) -> some View
    ) -> OverlayPlan {
        let find_place = { (board: BoardPlace) in CardPlace(size: size, source: find_source(board), board: board.size) }
        return OverlayPlan(
            is_dark: false,
            close: close,
            motion: { .scale(scale: 0.3, anchor: find_place($0).root).combined(with: .opacity) },
            draw: { AnyView(draw(find_place($0))) }
        )
    }
}

/// A card of glass at a place of the board.
struct FloatingCard<Content: View>: View {
    let label: String
    let place: CardPlace
    let close: () -> Void
    @ViewBuilder let content: Content

    @Environment(\.glass_settings) private var _settings

    /// From the edge of the card to its rows.
    static var PADDING: Double { 6 }
    private static var _RADIUS: Double { 20 }

    var body: some View {
        ScrollView {
            content.padding(Self.PADDING)
        }
        .scrollBounceBehavior(.basedOnSize)
        .environment(\.is_on_glass, true)
        .frame(width: place.frame.width, height: place.frame.height)
        .clipShape(GlassShape(radius: Self._RADIUS, corner: _settings.corner))
        .background { Pane(kind: .MENU, radius: Self._RADIUS) }
        .background { GlassShadow(radius: Self._RADIUS) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
        .offset(x: place.frame.minX, y: place.frame.minY)
    }
}

/// The shadow below glass that lies above the page.
struct GlassShadow: View {
    let radius: Double

    var body: some View {
        Plate(radius: radius)
            .foregroundStyle(.black.opacity(0.34))
            .blur(radius: 20)
            .offset(y: 10)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
