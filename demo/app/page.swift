/// All pages of the app, in the order of the sidebar.

import facet

enum Page: Hashable {
    case START, GLASS
    case PART(Part)

    var title: String {
        switch self {
        case .START: "Introduction"
        case .GLASS: "Set the glass"
        case .PART(let part): part.guide.title
        }
    }

    /// How the room looks when the page opens.
    var scene: RoomScene {
        switch self {
        case .START: RoomScene(place: 0.55, zoom: 1.15)
        case .GLASS: RoomScene(turn: 140, place: 0.55, zoom: 1.15)
        case .PART(let part): part.guide.scene
        }
    }
}

enum Part: String, CaseIterable {
    case ROOM, CARD, SCROLL_AREA
    case BUTTON, MENU, CONTEXT_MENU, TOOLBAR
    case SWITCH, CHECKBOX, RADIO_GROUP, SEGMENTED_CONTROL, SELECT, COMBOBOX
    case SLIDER, STEPPER, INPUT, SEARCH_FIELD
    case TAB_BAR, SIDEBAR
    case DIALOG, MODAL, SHEET
    case PROGRESS, SPINNER
}

/// Finds the pages with this text in their title. A group without a page goes away.
func find_pages(_ query: String) -> [SidebarGroup<Page>] {
    let groups = _GROUPS.map { group in
        let pages = group.pages.filter { query.isEmpty || $0.title.localizedStandardContains(query) }
        return SidebarGroup(group.title, items: pages.map { GlassItem($0.title, value: $0) })
    }
    return groups.filter { !$0.items.isEmpty }
}

private struct _Group {
    let title: String
    let pages: [Page]

    init(_ title: String, _ parts: [Part]) {
        self.init(title, pages: parts.map(Page.PART))
    }

    init(_ title: String, pages: [Page]) {
        self.title = title
        self.pages = pages
    }
}

private let _GROUPS = [
    _Group("Start", pages: [.START, .GLASS]),
    _Group("Surfaces", [.ROOM, .CARD, .SCROLL_AREA]),
    _Group("Actions", [.BUTTON, .MENU, .CONTEXT_MENU, .TOOLBAR]),
    _Group("Choices", [.SWITCH, .CHECKBOX, .RADIO_GROUP, .SEGMENTED_CONTROL, .SELECT, .COMBOBOX]),
    _Group("Values", [.SLIDER, .STEPPER, .INPUT, .SEARCH_FIELD]),
    _Group("Navigation", [.TAB_BAR, .SIDEBAR]),
    _Group("Overlays", [.DIALOG, .MODAL, .SHEET]),
    _Group("Status", [.PROGRESS, .SPINNER]),
]
