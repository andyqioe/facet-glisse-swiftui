/// Shows menus, dialogs and sheets above the page. A Room has one board, and its parts put their overlays on it.
///
/// A part gives its overlay to the board with a preference. Thus an overlay goes away when its part goes away.

import SwiftUI

struct Overlay: Identifiable {
    let id: AnyHashable
    /// The name for VoiceOver.
    let label: String
    /// The part that the overlay belongs to.
    let source: Anchor<CGRect>
    /// 0 for the overlays of the page, and 1 for a menu in a dialog.
    let depth: Int
    let plan: OverlayPlan
}

/// What the board shows, and how.
struct OverlayPlan {
    /// Makes the page dark below the overlay.
    var is_dark = true
    /// A tap outside the overlay calls this. nil when the reader must give an answer.
    var close: (() -> Void)?
    /// How the overlay comes and goes.
    let motion: @MainActor (BoardPlace) -> AnyTransition
    /// The overlay gets all of the board. It selects its own place there.
    let draw: @MainActor (BoardPlace) -> AnyView
}

/// The space that an overlay can use.
struct BoardPlace {
    /// The place of the part that opened the overlay.
    let source: CGRect
    let size: CGSize
}

struct OverlayKey: PreferenceKey {
    static var defaultValue: [Overlay] { [] }

    static func reduce(value: inout [Overlay], nextValue: () -> [Overlay]) {
        value += nextValue()
    }
}

extension EnvironmentValues {
    @Entry var overlay_depth = 0
}

extension View {
    /// Shows an overlay above the page while `is_open` is true.
    func board_overlay(_ label: String, is_open: Bool, plan: OverlayPlan) -> some View {
        modifier(_OverlaySource(label: label, is_open: is_open, plan: plan))
    }

    /// Two levels are sufficient: a menu can open in a dialog.
    func overlay_board() -> some View {
        modifier(_OverlayBoard(depth: 0)).modifier(_OverlayBoard(depth: 1))
    }
}

private struct _OverlaySource: ViewModifier {
    let label: String
    let is_open: Bool
    let plan: OverlayPlan
    @Namespace private var _id
    @Environment(\.overlay_depth) private var _depth

    func body(content: Content) -> some View {
        content.transformAnchorPreference(key: OverlayKey.self, value: .bounds) { overlays, source in
            guard is_open else { return }
            overlays.append(Overlay(id: _id, label: label, source: source, depth: _depth, plan: plan))
        }
    }
}

private struct _OverlayBoard: ViewModifier {
    let depth: Int
    @Environment(\.accessibilityReduceMotion) private var _is_still

    func body(content: Content) -> some View {
        content.overlayPreferenceValue(OverlayKey.self) { overlays in
            let shown = overlays.filter { $0.depth == depth }
            GeometryReader { space in
                ZStack(alignment: .topLeading) {
                    ForEach(shown) { overlay in
                        let place = BoardPlace(source: space[overlay.source], size: space.size)
                        _Scrim(label: overlay.label, plan: overlay.plan).transition(.opacity)
                        overlay.plan.draw(place)
                            .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
                            .transition(_is_still ? .opacity : overlay.plan.motion(place))
                    }
                }
                .frame(width: space.size.width, height: space.size.height, alignment: .topLeading)
                .animation(_is_still ? .easeOut(duration: 0.15) : .spring(duration: 0.32, bounce: 0.16), value: shown.map(\.id))
            }
            .environment(\.overlay_depth, depth + 1)
            .environment(\.is_on_glass, false)
        }
    }
}

/// Covers the page below the overlay. A tap on it closes the overlay.
private struct _Scrim: View {
    let label: String
    let plan: OverlayPlan

    var body: some View {
        Color.black
            .opacity(plan.is_dark ? 0.32 : 0)
            .ignoresSafeArea()
            .contentShape(.rect)
            .onTapGesture { plan.close?() }
            .accessibilityElement()
            .accessibilityLabel("Close \(label)")
            .accessibilityAddTraits(.isButton)
            .accessibilityHidden(plan.close == nil)
    }
}
