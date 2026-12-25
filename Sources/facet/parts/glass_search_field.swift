/// Finds things while you type.

import SwiftUI

public struct GlassSearchField: View {
    private let _label: String
    @Binding private var _text: String

    /// Change the results after each letter. Say it clearly when nothing agrees with the text.
    public init(_ label: String, text: Binding<String>) {
        _label = label
        __text = text
    }

    public var body: some View {
        GlassInput(_label, text: $_text, icon: Image(systemName: "magnifyingglass"), is_clearable: true)
            .submitLabel(.search)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .accessibilityAddTraits(.isSearchField)
    }
}
