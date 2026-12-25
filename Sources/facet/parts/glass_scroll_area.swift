/// Scrolls its content, and makes the edges soft where the content goes below a bar.

import SwiftUI

public struct GlassScrollArea<Content: View>: View {
    private let _bar: Double
    private let _foot: Double
    private let _content: Content

    /// The content that is out of sight, in points.
    @State private var _hidden = _Hidden(above: 0, below: 0)

    private static var _MIN_FADE: Double { 28 }

    /// `bar` and `foot` are the heights of the parts that lie above the content, at the top and at the bottom.
    public init(bar: Double = 0, foot: Double = 0, @ViewBuilder content: () -> Content) {
        _bar = bar
        _foot = foot
        _content = content()
    }

    public var body: some View {
        ScrollView {
            _content.padding(.top, _bar).padding(.bottom, _foot)
        }
        .onScrollGeometryChange(for: _Hidden.self, of: _Hidden.init) { _hidden = $1 }
        .mask {
            VStack(spacing: 0) {
                _draw_edge(height: max(_bar, Self._MIN_FADE), hidden: _hidden.above, start: .top)
                Color.black
                _draw_edge(height: max(_foot, Self._MIN_FADE), hidden: _hidden.below, start: .bottom)
            }
            .ignoresSafeArea()
        }
    }

    /// The edge becomes soft slowly, while the content goes out of sight.
    private func _draw_edge(height: Double, hidden: Double, start: UnitPoint) -> some View {
        let share = min(max(hidden / height, 0), 1)
        let end: UnitPoint = start == .top ? .bottom : .top
        return LinearGradient(colors: [.black.opacity(1 - share), .black], startPoint: start, endPoint: end).frame(height: height)
    }
}

private struct _Hidden: Equatable {
    var above: Double
    var below: Double
}

extension _Hidden {
    init(_ scroll: ScrollGeometry) {
        above = scroll.contentOffset.y + scroll.contentInsets.top
        below = scroll.contentSize.height + scroll.contentInsets.bottom - scroll.contentOffset.y - scroll.containerSize.height
    }
}
