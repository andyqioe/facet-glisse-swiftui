/// One room for all pages. Each page only changes the scene, thus the light moves from page to page.

import facet
import SwiftUI

struct DemoView: View {
    @State private var _page: Page
    @State private var _scene: RoomScene
    @State private var _settings = GlassSettings()
    @State private var _query = ""
    /// On an iPad, there is space for the pages beside the content.
    @State private var _shows_pages = UIDevice.current.userInterfaceIdiom == .pad

    init(page: Page) {
        __page = State(initialValue: page)
        __scene = State(initialValue: page.scene)
    }

    var body: some View {
        Room(_scene, on_turn: { _scene.turn = $0 }) {
            GlassSidebar("Facet", groups: find_pages(_query), selection: $_page, is_open: $_shows_pages) {
                GlassSearchField("Find a page", text: $_query)
            } page: {
                _open_page().id(_page)
            }
        }
        .glass_settings(_settings)
        .onChange(of: _page) { _scene = _page.scene }
    }

    @ViewBuilder
    private func _open_page() -> some View {
        switch _page {
        case .START: StartPage { _page = $0 }
        case .GLASS: GlassPage(settings: $_settings)
        case .PART(let part): PartPage(part: part, scene: $_scene)
        }
    }
}

/// The layout of all pages: the free wall is above, and the text is on a card at the bottom.
///
/// The reader can drag the crystal where the wall is free. When there is no space for all of the page, it scrolls.
struct PageLayout<Wall: View, Card: View>: View {
    @ViewBuilder let wall: Wall
    @ViewBuilder let card: Card

    private static var _MAX_WIDTH: Double { 440 }

    var body: some View {
        ViewThatFits(in: .vertical) {
            _stack
            ScrollView { _stack }
        }
        .ignoresSafeArea(.keyboard)
    }

    private var _stack: some View {
        VStack(spacing: Gap.PART) {
            wall.frame(maxWidth: Self._MAX_WIDTH, maxHeight: .infinity)
            GlassCard {
                card.frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: Self._MAX_WIDTH)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16)
        .padding(.bottom, Gap.TIGHT)
    }
}
