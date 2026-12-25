/// The colors of Facet as SwiftUI styles.

import SwiftUI

extension Tint: ShapeStyle {
    public var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    public func resolve(in environment: EnvironmentValues) -> Color {
        color
    }
}
