/// Comes up from the bottom edge, with a small task that belongs to the page.

import SwiftUI

extension View {
    /// Drag the sheet down, or tap outside, to close it. `title` is at the top of the sheet.
    /// With `stops`, the sheet also stops at these heights, in points. The first one is the height at the start.
    public func glass_sheet(
        _ title: String,
        is_open: Binding<Bool>,
        stops: [Double] = [],
        @ViewBuilder content: @escaping () -> some View
    ) -> some View {
        let close = { is_open.wrappedValue = false }
        let plan = OverlayPlan(close: close, motion: { _ in .move(edge: .bottom) }) { board in
            AnyView(_Sheet(title: title, stops: stops, close: close, board: board, content: content()))
        }
        return board_overlay(title, is_open: is_open.wrappedValue, plan: plan)
    }
}

private struct _Sheet<Content: View>: View {
    let title: String
    let stops: [Double]
    let close: () -> Void
    let board: BoardPlace
    let content: Content

    /// The height of the sheet when it shows all of its content.
    @State private var _full_height = 0.0
    /// The height that the reader selected with a drag. nil before the first drag.
    @State private var _height: Double?
    @GestureState private var _drag = 0.0

    private static var _RADIUS: Double { 36 }
    private static var _MAX_WIDTH: Double { 580 }
    private static var _MARGIN: Double { 8 }
    /// Above the end of its way, the sheet follows the finger only a little.
    private static var _STRETCH: Double { 0.15 }

    var body: some View {
        let height = _rest_height - _drag
        let shift = max(_rest_height - height, 0)
        let stretch = max(height - _rest_height, 0)
        VStack(spacing: 0) {
            _bar
            content.padding(.horizontal, Gap.PART).padding(.bottom, Gap.PART)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: Double.self) { $0.size.height } action: { _full_height = $0 }
        .frame(height: _rest_height + _find_stretch(stretch), alignment: .top)
        .clipped()
        .overlay_card(title, kind: .SHEET, radius: Self._RADIUS, padding: 0)
        .frame(maxWidth: Self._MAX_WIDTH)
        .padding(Self._MARGIN)
        .offset(y: shift)
        .simultaneousGesture(_drag_gesture)
        .accessibilityAction(.escape, close)
        .animation(.spring(duration: 0.3, bounce: 0.1), value: _drag == 0)
        .frame(width: board.size.width, height: board.size.height, alignment: .bottom)
    }

    private var _bar: some View {
        VStack(spacing: 10) {
            Capsule().fill(Tint.IVORY.fade(0.4)).frame(width: 36, height: 5).accessibilityHidden(true)
            Text(title).text_style(.SUBHEAD).accessibilityAddTraits(.isHeader)
        }
        .padding(.top, 7)
        .padding(.bottom, Gap.LINE)
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
    }

    // MARK: - Heights

    private var _rests: [Double] {
        let limit = board.size.height - 2 * Self._MARGIN
        let heights = stops.isEmpty ? [_full_height] : stops
        return heights.map { min($0, limit) }
    }

    private var _rest_height: Double {
        _height ?? _rests.first ?? _full_height
    }

    /// Between two stops, the sheet follows the finger. Above the last stop, it holds back.
    private func _find_stretch(_ stretch: Double) -> Double {
        let free_way = max((_rests.max() ?? 0) - _rest_height, 0)
        return min(stretch, free_way) + max(stretch - free_way, 0) * Self._STRETCH
    }

    private var _drag_gesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .updating($_drag) { drag, shift, _ in shift = drag.translation.height }
            .onEnded { _settle(at: _rest_height - $0.predictedEndTranslation.height) }
    }

    /// The sheet goes to the nearest stop. Below half of the lowest stop, it closes.
    private func _settle(at height: Double) {
        let lowest = _rests.min() ?? 0
        if height < lowest / 2 { return close() }
        _height = _rests.min { abs($0 - height) < abs($1 - height) }
    }
}
