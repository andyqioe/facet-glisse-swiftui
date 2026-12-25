/// Holds the pages of an app in a column of glass, beside the content.

import SwiftUI

public struct SidebarGroup<Value: Hashable>: Identifiable {
    public let label: String
    public let items: [GlassItem<Value>]

    /// Put pages in groups with a label when there are more than about 7.
    public init(_ label: String, items: [GlassItem<Value>]) {
        self.label = label
        self.items = items
    }

    public var id: String {
        label
    }
}

/// In a narrow window, the column lies above the page, and it closes after each choice.
/// While the column is closed, a round button at the top of the page opens it.
public struct GlassSidebar<Value: Hashable, Header: View, Page: View>: View {
    private let _title: String
    private let _groups: [SidebarGroup<Value>]
    @Binding private var _selection: Value
    @Binding private var _is_open: Bool
    private let _header: Header
    private let _page: Page

    @Environment(\.horizontalSizeClass) private var _width_class

    private static var _WIDTH: Double { 268 }
    private static var _MARGIN: Double { 8 }

    /// `header` is below the title. It is a good place for a GlassSearchField.
    public init(
        _ title: String,
        groups: [SidebarGroup<Value>],
        selection: Binding<Value>,
        is_open: Binding<Bool>,
        @ViewBuilder header: () -> Header = { EmptyView() },
        @ViewBuilder page: () -> Page
    ) {
        _title = title
        _groups = groups
        __selection = selection
        __is_open = is_open
        _header = header()
        _page = page()
    }

    public var body: some View {
        let is_narrow = _width_class == .compact
        HStack(spacing: 0) {
            if _is_open && !is_narrow { _column.padding(Self._MARGIN).transition(.move(edge: .leading).combined(with: .opacity)) }
            _page
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaInset(edge: .top, alignment: .leading, spacing: 0) { _open_button }
        }
        .animation(.spring(duration: 0.32, bounce: 0.1), value: _is_open)
        .board_overlay(_title, is_open: _is_open && is_narrow, plan: _plan)
    }

    /// In a narrow window, the button stays there below the open column. Thus the page does not move.
    @ViewBuilder
    private var _open_button: some View {
        let is_hidden = _is_open && _width_class != .compact
        if !is_hidden {
            GlassButton("Open \(_title)", icon: _ICON, is_round: true) { _is_open = true }.padding(.horizontal, 16).padding(.vertical, 4)
        }
    }

    private var _plan: OverlayPlan {
        OverlayPlan(close: { _is_open = false }, motion: { _ in .move(edge: .leading) }) { board in
            AnyView(
                _column
                    .background { GlassShadow(radius: CARD_RADIUS) }
                    .padding(Self._MARGIN)
                    .frame(height: board.size.height)
            )
        }
    }

    // MARK: - The column

    private var _column: some View {
        VStack(alignment: .leading, spacing: Gap.LINE) {
            HStack {
                Text(_title).text_style(.SUBHEAD).padding(.leading, 12).accessibilityAddTraits(.isHeader)
                Spacer()
                GlassButton("Close \(_title)", icon: _ICON, is_round: true) { _is_open = false }
            }
            _header
            GlassScrollArea {
                VStack(alignment: .leading, spacing: 2) { ForEach(_groups, content: _draw_group) }
            }
            .scrollIndicators(.hidden)
        }
        .environment(\.is_on_glass, true)
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .frame(width: Self._WIDTH)
        .background { Pane(kind: .SHEET, radius: CARD_RADIUS) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(_title)
    }

    @ViewBuilder
    private func _draw_group(_ group: SidebarGroup<Value>) -> some View {
        Text(group.label)
            .text_style(.TINY)
            .foregroundStyle(Tint.IVORY_SOFT)
            .padding(.leading, 12)
            .padding(.top, Gap.LINE)
            .padding(.bottom, 2)
            .accessibilityAddTraits(.isHeader)
        ForEach(group.items) { item in
            let is_on = item.value == _selection
            Button { _open_page(item.value) } label: {
                HStack(spacing: 10) {
                    item.icon?.foregroundStyle(Tint.GOLD).frame(width: 20)
                    Text(item.label)
                }
            }
            .buttonStyle(RowStyle(is_on: is_on, height: 40))
            .accessibilityAddTraits(is_on ? .isSelected : [])
        }
    }

    private func _open_page(_ value: Value) {
        _selection = value
        if _width_class == .compact { _is_open = false }
    }
}

private let _ICON = Image(systemName: "sidebar.leading")
