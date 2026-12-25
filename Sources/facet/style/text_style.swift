/// The type of Facet: one family, with one style for each job. The sizes follow the text size of the reader.

import CoreText
import SwiftUI

public enum TextStyle: CaseIterable, Sendable {
    /// The name of a page. Use it one time on a page.
    case TITLE
    /// The head of a section.
    case HEADING
    /// The head of a card or a sheet.
    case SUBHEAD
    /// Text in sentences.
    case BODY
    /// The text beside a control.
    case LABEL
    /// Notes and values.
    case NOTE
    /// The smallest label, such as the name of a tab.
    case TINY
}

private struct _Cut {
    let font: String
    let size: Double
    let base: Font.TextStyle
    var tracking = 0.0
    var leading = 0.0
}

private let _CUTS: [TextStyle: _Cut] = [
    .TITLE: _Cut(font: "Commissioner-Light", size: 44, base: .largeTitle, tracking: -0.97),
    .HEADING: _Cut(font: "Commissioner-Regular", size: 24, base: .title2, tracking: -0.29),
    .SUBHEAD: _Cut(font: "Commissioner-SemiBold", size: 17, base: .headline),
    .BODY: _Cut(font: "Commissioner-Regular", size: 17, base: .body, leading: 5),
    .LABEL: _Cut(font: "Commissioner-Medium", size: 15, base: .subheadline),
    .NOTE: _Cut(font: "Commissioner-Regular", size: 13, base: .footnote, leading: 3),
    .TINY: _Cut(font: "Commissioner-SemiBold", size: 11, base: .caption2),
]

extension View {
    @ViewBuilder
    public func text_style(_ style: TextStyle) -> some View {
        if HAS_FONTS, let cut = _CUTS[style] {
            font(.custom(cut.font, size: cut.size, relativeTo: cut.base)).tracking(cut.tracking).lineSpacing(cut.leading)
        } else {
            self
        }
    }
}

/// The font files are in the package. The first text of the app loads them.
let HAS_FONTS = _load_fonts()

private func _load_fonts() -> Bool {
    let files = Bundle.module.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
    for file in files { CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil) }
    return !files.isEmpty
}
